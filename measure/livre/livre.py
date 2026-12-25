"""Modèle livré : apprentissage et note sur l'entraînement seul. Chiffres agrégés seulement ; le modèle part vers le dépôt privé."""
import json, os, pickle, sys, time
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
import multiprocessing as mp
from pathlib import Path
import numpy as np
ICI = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ICI / "banc"), str(ICI / "audit")]
sys.argv = [sys.argv[0], "ina"]
from commun import *
sys.path.insert(0, str(ROOT / "api/src"))
import audit
from antenly_api.eval import boundaries
from antenly_api.segmentation import classifier, segmenter, yamnet

W.mkdir(parents=True, exist_ok=True)
VUES = ("archive", "neuf")  # fichier connu de l'archive ; même fichier traité comme un audio neuf
COEURS = int(os.environ.get("COEURS", "4"))
etape = lambda m: Path("/tmp/etape").write_text(m)


def un(job):
    f, segs = job; p = CORPUS / f; memo = {}
    vrai = yamnet.analyse
    segmenter.yamnet.analyse = lambda pcm: memo.setdefault("y", None) or memo.__setitem__("y", vrai(pcm)) or memo["y"]
    sec, lignes = {}, {}
    try:
        for v in VUES:
            t = time.time()
            a = segmenter.analyse_file(p, classify=False, with_yamnet=True, file_name=f, **({} if v == "archive" else {"archive_path": "/nul/a.csv"}))
            sec[v] = time.time() - t
            lignes[v] = [{"id": s["id"], "station": s["station"], "classifier_features": a.classification_features(s["start_ms"], s["end_ms"]),
                          "yamnet_features": a.yamnet.window(s["start_ms"], s["end_ms"]).astype(float).tolist()} for s in segs]
            with open(W / f"{v}-{cle(f)}.pkl", "wb") as h:
                pickle.dump(a, h)
    finally:
        segmenter.yamnet.analyse = vrai
    return f, lignes, sec, a.duration_ms / 1000


def item(s, l, avec):
    return {"features": np.array(l["classifier_features"]), "yamnet": np.array(l["yamnet_features"]) if avec else None, "file": s["file"], "station": s["station"], "class": s["class"], "overlap": s["overlap_music_speech"]}


def pli(job):
    """Un pli, une variante : apprend ailleurs, juge les fichiers du pli sur les deux chemins."""
    nom, k, app, avec, reg, spans = job
    S, L, P = pickle.loads((W / "donnees.pkl").read_bytes())
    classifier.CLASSIFIER_REG = reg
    classifier.fit_softmax.__kwdefaults__["reg"] = reg
    tr = [s for s in S if P[s["file"]] != k]; va = [s for s in S if P[s["file"]] == k]
    it = [item(s, L[v][s["id"]], avec) for s in tr for v in app]
    fit = classifier._fit_models(it, station_names=sorted({s["station"] for s in tr}), seed=SEED)
    art = classifier._build_artifact(it, seed=SEED, fit=fit)
    out = {"garde": art["autre_guard"], "seuil": art["overlap"]["threshold"]}
    for v in VUES:
        x = np.array([L[v][s["id"]]["classifier_features"] for s in va]); y = np.array([L[v][s["id"]]["yamnet_features"] for s in va]) if avec else None
        st = [s["station"] for s in va]
        pr = classifier.predict_artifact_batch(art, x, st, y)
        sans = classifier.predict_artifact_batch({**art, "autre_guard": {}}, x, st, y)
        out[v] = {s["id"]: (p["predicted_class"], p["overlap_music_speech"], p["overlap_score"], q["predicted_class"]) for s, p, q in zip(va, pr, sans)}
        if spans:
            out["spans-" + v] = {}
            for f in sorted({s["file"] for s in va}):
                a = pickle.loads((W / f"{v}-{cle(f)}.pkl").read_bytes())
                sp = classifier.classify_spans(a, art, station=next(s["station"] for s in va if s["file"] == f))
                out["spans-" + v][f] = [(b.start_ms, b.end_ms, b.label.value, b.overlap_music_speech) for b in sp]
    return nom, k, out


def aire(v, q):
    v, q = np.array(v), np.array(q); a, b = q[v], q[~v]
    return round(float(((a[:, None] > b).sum() + 0.5 * (a[:, None] == b).sum()) / (len(a) * len(b))), 3) if len(a) and len(b) else None


def note(S, r):
    n = audit.note(S, {i: t[0] for i, t in r.items()}, {i: t[1] for i, t in r.items()})
    prd = [s for s in S if not s["extra"] and s["class"] in PRD]
    n["global_sans_garde_autre"] = audit.tx(sum(r[s["id"]][3] == s["class"] for s in prd), len(prd))[:3]
    n["autre_devient_sans_garde"] = dict(Counter(r[s["id"]][3] for s in S if s["class"] == "autre"))
    n["confusion"] = {c: dict(Counter(r[s["id"]][0] for s in prd if s["class"] == c)) for c in PRD}
    n["precision"] = {c: [sum(r[s["id"]][0] == c == s["class"] for s in S if not s["extra"]), sum(r[s["id"]][0] == c for s in S if not s["extra"])] for c in PRD}
    d = [s for s in S if not s["extra"] and type(s["overlap_music_speech"]) is bool]
    n["drapeau_aire"] = aire([s["overlap_music_speech"] for s in d], [r[s["id"]][2] for s in d])
    par = [s for s in d if s["overlap_music_speech"] and s["class"] == "parole"]
    n["parole_superposee_sans_drapeau"] = [sum(not r[s["id"]][1] for s in par), len(par)]
    return n


def f1(S, sp):
    m = [{**s, "status": "reviewed"} for s in S if not s["extra"]]
    b = boundaries.boundary_f1_from_manifest(m, {f: sorted({x for a in l for x in a[:2]}) for f, l in sp.items()}, 2000)
    return {k: b[k] for k in ("predicted", "annotated", "matched", "precision", "recall", "f1", "files_measured") if k in b}


def par_spans(S, sp):
    """Classe et drapeau lus sur les segments réellement produits (recouvrement le plus long)."""
    r = {}
    for s in S:
        g = max(sp[s["file"]], key=lambda a: min(a[1], s["end_ms"]) - max(a[0], s["start_ms"]))
        r[s["id"]] = (g[2], g[3], float(g[3]), g[2])
    return r


def main():
    n = garde(); S = segments(); par = defaultdict(list)
    for s in S:
        par[s["file"]].append(s)
    t0 = time.time(); L = {v: {} for v in VUES}; sec = Counter(); audio = 0.0; pannes = Counter(); ok = set()
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        fu = {f: pool.submit(un, (f, q)) for f, q in sorted(par.items())}
        for i, (f, q) in enumerate(fu.items()):
            try:
                _, l, sc, d = q.result(); ok.add(f); audio += d; sec.update(sc)
                for v in VUES:
                    L[v].update({x["id"]: x for x in l[v]})
            except Exception as e:
                pannes[type(e).__name__] += 1
            etape(f"fichiers {i + 1} sur {len(fu)} pannes {sum(pannes.values())}")
    assert not pannes, dict(pannes)
    out = {"fichiers": n, "segments": len(S), "heures_audio": round(audio / 3600, 1), "minutes_analyse": round((time.time() - t0) / 60, 1),
           "fois_temps_reel_par_coeur": {v: round(audio / sec[v], 1) for v in VUES}}
    save = lambda: (RES / "livre.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
    RES.mkdir(parents=True, exist_ok=True); save()
    P = plis(S); (W / "donnees.pkl").write_bytes(pickle.dumps((S, L, P)))
    # modèles livrables d'abord : entraînement complet, même fonction que la commande du produit
    lots = ROOT / "data/annotation/fr04-lots"; pay = {"predictions": [L[v][s["id"]] for v in VUES for s in S]}
    REGS = (0.014, 0.03, 0.1, 0.3)
    priv = Path(os.environ["PRIVE_DIR"]); priv.mkdir(parents=True, exist_ok=True); out["modeles"] = {}
    for reg in REGS:
        etape(f"modele {reg}")
        classifier.CLASSIFIER_REG = reg; classifier.fit_softmax.__kwdefaults__["reg"] = reg
        art = classifier.fit_artifact(pay, lots / "manifest-review-750-r2.json", extra=(pay, lots / "train-extra/manifest-train-extra.json"))
        split = json.loads((lots / "split.json").read_text())["files"]
        assert all(split[f] == "train" for f in art["training"]["files"])
        q = classifier.save_model(art, priv / f"modele-{reg}.json"); classifier.load_model(q)
        out["modeles"][str(reg)] = {"lignes": art["training"]["segments"], "classes": art["training"]["class_counts"], "axes": art["yamnet"]["axes"], "garde_autre": art["autre_guard"], "drapeau": art["overlap"]["oof_calibration"], "octets": q.stat().st_size}
    save()
    V = [("sans yamnet, appris archive", ("archive",), False, 0.1, False), ("yamnet, appris archive", ("archive",), True, 0.1, False), ("yamnet, appris neuf", ("neuf",), True, 0.1, False)]
    V += [(f"yamnet, appris archive+neuf, reg {r}", VUES, True, r, True) for r in REGS]
    res = defaultdict(dict)
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        fu = [pool.submit(pli, (v[0], k, *v[1:])) for v in V for k in range(K)]
        for i, q in enumerate(fu):
            nom, k, o = q.result(); res[nom][k] = o; etape(f"plis {i + 1} sur {len(fu)}")
    brut = {v: {f: [(b.start_ms, b.end_ms, b.label.value, b.overlap_music_speech) for b in pickle.loads((W / f"{v}-{cle(f)}.pkl").read_bytes()).spans] for f in par} for v in VUES}
    out["sans_modele"] = {v: {"note": note(S, par_spans(S, brut[v])), "frontieres": f1(S, brut[v]), "segments_produits": dict(Counter(a[2] for l in brut[v].values() for a in l))} for v in VUES}
    out["cv"] = {}
    for nom, *_, spans in V:
        o = {"gardes": [res[nom][k]["garde"] for k in range(K)]}
        for v in VUES:
            o[v] = note(S, {i: t for k in range(K) for i, t in res[nom][k][v].items()})
            if spans:
                sp = {f: l for k in range(K) for f, l in res[nom][k]["spans-" + v].items()}
                o[v + ", segments produits"] = {"note": note(S, par_spans(S, sp)), "frontieres": f1(S, sp), "produits": dict(Counter(a[2] for l in sp.values() for a in l)), "sous_1s": sum(a[1] - a[0] < 1000 for l in sp.values() for a in l)}
        out["cv"][nom] = o; save()
    out["termine"] = True; save()


if __name__ == "__main__":
    main()
