"""Une seule épreuve : modèle livré, code livré, jeu tenu à l'écart. Aucun apprentissage, aucun réglage.

Les prédictions viennent de `segmenter._process_file`, les verdicts des évaluateurs du dépôt en ligne de commande.
Sortie publique : chiffres agrégés, sans fichier, segment ni radio. Le détail part vers le dépôt privé."""
import hashlib, json, multiprocessing as mp, os, subprocess, sys, time
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from liste import LOTS, MANIFESTE, ROOT, retenus

sys.path.insert(0, str(ROOT / "api/src"))
CORPUS, W, RES, PRIVE = (Path(os.environ[k]) for k in ("CORPUS_DIR", "BANC_TMP", "RESULT_DIR", "PRIVE_DIR"))
VUES = {"neuf": "/nul/archive.csv", "archive": None}  # audio traité comme jamais vu ; analyse déjà connue de l'archive
COEURS = int(os.environ.get("COEURS", "4"))
etape = lambda m: Path("/tmp/etape").write_text(m)


def un(job):
    """Chemin du produit, en gardant à côté les segments avant et après le modèle."""
    vue, fichier, segs = job
    from antenly_api.segmentation import classifier, segmenter
    vu, vrai = {}, classifier.classify_spans
    def garde(a, m, **k):
        vu["avant"], vu["apres"] = a.spans, vrai(a, m, **k)
        return vu["apres"]
    classifier.classify_spans = garde
    try:
        o = segmenter._Options(str(CORPUS), str(W / "fp"), True, VUES[vue] or str(segmenter.DEFAULT_INA_ARCHIVE), "ina", str(segmenter.SHIPPED_MODEL), False)
        nom, lignes, bornes, spans, raison = segmenter._process_file((fichier, segs, o))
    finally:
        classifier.classify_spans = vrai
    plat = lambda l: [[s.start_ms, s.end_ms, s.label.value, bool(s.overlap_music_speech)] for s in l]
    return vue, nom, [{k: v for k, v in r.items() if not k.endswith("features")} for r in lignes], bornes, spans, raison, {k: plat(v) for k, v in vu.items()}


def commande(module, *args):
    r = subprocess.run([sys.executable, "-m", f"antenly_api.eval.{module}", "--manifest", str(MANIFESTE), "--seed", "20261102", "--split=test", *args],
                       cwd=ROOT, env=os.environ | {"PYTHONPATH": str(ROOT / "api/src")}, capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError(f"evaluateur {module} code {r.returncode}")
    return json.loads(r.stdout)


def commun_ms(a, b):
    return max(0, min(a[1], b[1]) - max(a[0], b[0]))


def isc8(segs, lignes, produits):
    """`autre` devient-il musique ? Extraits relus, segments produits au même endroit, puis tout le son."""
    pred = {r["id"]: r["predicted_class"] for r in lignes}; relus = [s for s in segs if s["class"] == "autre"]
    dominant = lambda s: Counter({c: 0 for c in ("autre",)}) + sum((Counter({p[2]: commun_ms((s["start_ms"], s["end_ms"]), p)}) for p in produits[s["file"]]["apres"]), Counter())
    dom = [dominant(s) for s in relus]; ms = Counter(); touches = 0
    for p in produits.values():
        for a in p["avant"]:
            if a[2] == "autre":
                d = Counter()
                for b in p["apres"]:
                    d[b[2]] += commun_ms(a, b)
                ms += d; touches += d["musique"] > 0
    return {"extraits_relus_autre": len(relus), "extraits_autre_devient": dict(Counter(pred[s["id"]] for s in relus)),
            "segments_produits_autre_devient": dict(Counter(d.most_common(1)[0][0] if d else "rien" for d in dom)),
            "relus_autre_touches_par_musique": sum(d["musique"] > 0 for d in dom),
            "son_entier": {"segments_autre_avant_modele": sum(a[2] == "autre" for p in produits.values() for a in p["avant"]), "dont_touches_par_musique": touches,
                           "secondes_autre_par_classe_finale": {c: round(v / 1000, 1) for c, v in ms.items()}},
            "verdict_extraits_relus": "PASS" if relus and not any(pred[s["id"]] == "musique" for s in relus) and not any(d and d.most_common(1)[0][0] == "musique" for d in dom) else "FAIL" if relus else "NO_OBSERVATION"}


def public(seg, bor):
    """Agrégats seulement : ni identifiant, ni fichier, ni nom de radio."""
    ps = seg["per_station"]; p = {k: seg[k] for k in ("split_test", "per_class", "overlap_flag")}
    for bloc in p.values():
        for k in ("files_test", "missing_ids", "corpus"):
            if not isinstance(bloc.get(k), (int, float)):
                bloc.pop(k, None)
    p["per_station"] = {k: ps[k] for k in ("verdict", "verdict_components", "station_spread", "station_spread_threshold", "station_spread_verdict", "station_spread_by_class")} | {"stations": len(ps["by_station"])}
    p["boundaries"] = {k: v for k, v in bor.items() if k not in ("per_file", "missing_files")} | {"fichiers_absents": len(bor["missing_files"])}
    return p


def main():
    segs = retenus(); par = {}
    for s in segs:
        par.setdefault(s["file"], []).append(s)
    la = {str(p.relative_to(CORPUS)) for p in CORPUS.rglob("*.opus")}
    assert la == set(par), "audio présent différent de la liste attendue"
    from antenly_api.segmentation import segmenter
    entraines = set(json.loads(Path(segmenter.SHIPPED_MODEL).read_text())["training"]["files"])
    assert entraines and not entraines & la, "fichier d'épreuve vu à l'entraînement"
    (W / "fp").mkdir(parents=True, exist_ok=True); RES.mkdir(parents=True, exist_ok=True); PRIVE.mkdir(parents=True, exist_ok=True); t0 = time.time()
    lus = {v: {"predictions": [], "boundaries": {}, "spans": {}, "produits": {}} for v in VUES}; pannes = Counter()
    jobs = [(v, f, l) for f, l in sorted(par.items()) for v in VUES]
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        for i, (v, f, lignes, bornes, spans, raison, prod) in enumerate(pool.map(un, jobs)):
            if raison is not None:
                pannes[v] += 1; continue
            o = lus[v]; o["predictions"] += lignes; o["boundaries"][f] = bornes; o["spans"][f] = spans; o["produits"][f] = prod
            etape(f"analyses {i + 1} sur {len(jobs)}")
    assert not pannes, dict(pannes)
    sha = lambda p: hashlib.sha256(Path(p).read_bytes()).hexdigest()[:16]
    out = {"commit": subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()[:8], "modele": sha(segmenter.SHIPPED_MODEL), "manifeste": sha(MANIFESTE),
           "fichiers": len(par), "segments": len(segs), "classes": dict(Counter(s["class"] for s in segs)), "minutes": round((time.time() - t0) / 60, 1), "vues": {}}
    detail = {}
    for v, o in lus.items():
        assert {r["id"] for r in o["predictions"]} == {s["id"] for s in segs}, "segment sans prédiction"
        chemin = PRIVE / f"modele-predictions-{v}.json"; chemin.write_text(json.dumps({"schema": "fr04-predictions-v1", "vue": v} | o, ensure_ascii=False, separators=(",", ":")))
        seg = commande("segmentation", "--per-class", "--per-station", "--overlap-flag", "--predictions", str(chemin)); bor = commande("boundaries", "--tolerance=2s", "--predictions", str(chemin))
        detail[v] = json.loads(json.dumps({"segmentation": seg, "boundaries": bor})); out["vues"][v] = public(seg, bor) | {"isc8": isc8(segs, o["predictions"], o["produits"])}
    (PRIVE / "modele-rapport.json").write_text(json.dumps(detail, ensure_ascii=False, separators=(",", ":")))
    out["termine"] = True; (RES / "epreuve.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
