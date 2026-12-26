"""Quatre réglages comparés en validation croisée, entraînement seul : avant, étape 1, étape 2, les deux.

Étape 1 : un morceau de moins de 4 s à l'intérieur d'une pub ou d'un jingle garde la classe du bloc.
Étape 2 : mémoire des sons répétés de la même radio, sans le fichier noté.
Sortie publique : chiffres agrégés. Les cas et les notes de chaque segment partent vers le dépôt privé."""
import sys, re
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "livre"))
from livre import *
import livre
from datetime import datetime, timezone
from antenly_api.segmentation import memory
from antenly_api.segmentation._bridge import modules

MODES = ("autres", "passe")  # toutes les autres heures de la radio ; seulement celles déjà diffusées
# colonne -> (mémoire, étape 1)
COLONNES = {"avant": (None, False), "etape 1": (None, True), "etape 2": ("autres", False), "les deux": ("autres", True),
            "etape 2, deja passes": ("passe", False), "les deux, deja passes": ("passe", True)}
FRAGMENTS = classifier._block_fragments
heure = lambda f: datetime.strptime(re.search(r"(\d{8}T\d{6})Z", f)[1], "%Y%m%dT%H%M%S").replace(tzinfo=timezone.utc)


def analyse(job):
    """Analyse du fichier (archive et neuf) ; garde les répétitions brutes et les empreintes."""
    f, segs = job; vrai = segmenter.repetition_segments; brut = []
    segmenter.repetition_segments = lambda p, c=None: brut.append(vrai(p, W / "fp")) or list(brut[-1])
    try:
        r = livre.un(job)
    finally:
        segmenter.repetition_segments = vrai
    if not brut:
        vrai(CORPUS / f, W / "fp")
    (W / f"rep-{cle(f)}.pkl").write_bytes(pickle.dumps(brut[-1] if brut else []))
    return r


def souvenir(job):
    """Mémoire de la radio sans le fichier noté, puis passages reconnus dans ce fichier."""
    f, mode, radio = job; autres = [memory.Source(CORPUS / g, g, heure(g)) for g in radio if g != f]
    if mode == "passe":
        autres = memory.recent(autres, heure(f))
    assert f not in {s.name for s in autres}
    train = {g for g, x in json.loads((LOTS / "split.json").read_text())["files"].items() if x == "train"}
    sons = memory.discover(autres, allowed=train, cache_dir=W / "fp"); d = W / f"mem-{mode}-{cle(f)}"
    m = memory.StationMemory.build(sons, d); t = time.time()
    vus = m.recognise(segmenter.to_8k(segmenter.decode_16k(CORPUS / f))) if sons else []
    poids = m.index.stat().st_size if m.index.exists() else 0
    for p in d.iterdir():
        p.unlink()
    d.rmdir(); (W / f"vus-{mode}-{cle(f)}.pkl").write_bytes(pickle.dumps(vus))
    return f, mode, {"sources": len(autres), "sons": len(sons), "passages": len(vus), "s": time.time() - t, "octets": poids, "classes": dict(Counter(s.label.value for s in vus))}


def avec_memoire(a, f, mode):
    """La même analyse, avec les sons en mémoire posés par le chemin du produit."""
    if mode is None:
        return a
    vus = pickle.loads((W / f"vus-{mode}-{cle(f)}.pkl").read_bytes())
    if not vus:
        return a
    t = segmenter.overlay_timeline(a.ina_layer, segmenter.merge_repeats(pickle.loads((W / f"rep-{cle(f)}.pkl").read_bytes()), vus))
    return replace(a, timeline=t, spans=segmenter._segment_timeline(t, a.speech, a.music, a.low_ratio, a.duration_ms, a.smoothing))


def bloc(s, pred, sp):
    """Étape 1 sur un extrait : un morceau court prend la classe de la pub ou du jingle produit autour."""
    a, b = s["start_ms"], s["end_ms"]
    if b - a < classifier.FRAGMENT_MAX_MS:
        g = max(sp, key=lambda x: min(x[1], b) - max(x[0], a))
        if g[2] in ("pub", "jingle") and 2 * (min(g[1], b) - max(g[0], a)) >= b - a:
            return (g[2], *pred[1:])
    return pred


def pli(k):
    S, L, P, MES = pickle.loads((W / "donnees.pkl").read_bytes())
    tr = [s for s in S if P[s["file"]] != k]; va = [s for s in S if P[s["file"]] == k]
    it = [item(s, L[v][s["id"]], True, None) for s in tr for v in VUES]
    art = classifier._build_artifact(it, seed=SEED, fit=classifier._fit_models(it, station_names=sorted({s["station"] for s in tr}), seed=SEED))
    decide = classifier._decide  # garde les probabilités à côté du verdict
    classifier._decide = lambda q, p, *r: decide(q, p, *r) | {"p": [round(1000 * float(x)) for x in p]}
    out = {"seuil": art["overlap"]["threshold"], "classes": list(art["class_model"]["classes"]), "col": {}, "notes": {}}
    for v in VUES:
        for nom, (mode, etape1) in COLONNES.items():
            if mode and (v == "archive" or mode not in MES):
                continue
            ext, spans, notes = {}, {}, {}
            for f in sorted({s["file"] for s in va}):
                ici = [s for s in va if s["file"] == f]; st = ici[0]["station"]
                a = avec_memoire(pickle.loads((W / f"{v}-{cle(f)}.pkl").read_bytes()), f, mode)
                classifier._block_fragments = FRAGMENTS if etape1 else (lambda *_: {})
                sp = spans[f] = [(b.start_ms, b.end_ms, b.label.value, b.overlap_music_speech) for b in classifier.classify_spans(a, art, station=st)]
                for s, p in zip(ici, classifier.classify_windows(a, art, [(s["start_ms"], s["end_ms"]) for s in ici], station=st)):
                    t = (p["predicted_class"], p["overlap_music_speech"], p["overlap_score"], p["predicted_class"]); ext[s["id"]] = bloc(s, t, sp) if etape1 else t
                if not etape1 and mode != "passe":  # notes de chaque segment, pour rejouer une règle sans nouveau run
                    q = [(b.start_ms, b.end_ms) for b in a.spans]
                    notes[f] = [[*w, b.label.value[:2], int(a.is_repeated(*w)), *r["p"], round(1000 * r["overlap_score"])] for w, b, r in zip(q, a.spans, classifier.classify_windows(a, art, q, station=st))]
            out["col"][v, nom] = (ext, spans)
            if notes:
                out["notes"][v, nom] = notes
    return k, out


def decision(o):
    """Règle fixée avant le run : étape 2 contre avant, audio neuf, segments produits."""
    a, b = (o[c]["segments"] for c in ("avant", "etape 2")); r = lambda x, c: 100 * x["note"]["rappel"][c][0] / max(1, x["note"]["rappel"][c][1])
    fa = b["note"]["drapeau"]["fausses_alertes"]
    q = {"jingles_au_moins_8": b["note"]["rappel"]["jingle"][0] >= 8, "isc5_au_moins_0.85": b["frontieres"]["f1"] >= .85,
         "aucune_classe_ne_perd_plus_d_un_point": all(r(b, c) >= r(a, c) - 1 for c in PRD), "isc10_fausses_alertes_sous_25": 100 * fa[0] / max(1, fa[1]) < 25}
    return q | {"garder": all(q.values())}


def main():
    n = garde(); S = segments(); par, radios = defaultdict(list), defaultdict(set); t0 = time.time()
    for s in S:
        par[s["file"]].append(s); radios[s["station"]].add(s["file"])
    (W / "fp").mkdir(parents=True, exist_ok=True); L = {v: {} for v in VUES}; pannes = Counter(); mem = defaultdict(list)
    ctx = mp.get_context("spawn")
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        for i, q in enumerate([pool.submit(analyse, j) for j in sorted(par.items())]):
            try:
                _, l, _, _ = q.result()
                for v in VUES:
                    L[v].update({x["id"]: x for x in l[v]})
            except Exception as e:
                pannes[type(e).__name__] += 1
            etape(f"fichiers {i + 1} sur {len(par)} pannes {sum(pannes.values())}")
    assert not pannes, dict(pannes)
    out = {"fichiers": n, "segments": len(S), "minutes_analyse": round((time.time() - t0) / 60, 1)}; RES.mkdir(parents=True, exist_ok=True)
    save = lambda: (RES / "memoire.json").write_text(json.dumps(out, ensure_ascii=False, indent=1)); save(); t1 = time.time()
    for m in MODES:  # la colonne qui décide d'abord ; l'autre seulement s'il reste le temps de la finir
        jobs = [(f, m, sorted(x)) for x in radios.values() for f in sorted(x)]
        if mem and (time.time() - t0) / 60 + 1.2 * (time.time() - t1) / 60 > 255:
            out["mode_omis_faute_de_temps"] = m; break
        with ProcessPoolExecutor(max(1, COEURS // 2), mp_context=ctx) as pool:  # la découverte prend 3 Go par processus
            for i, (_, _, c) in enumerate(pool.map(souvenir, jobs)):
                mem[m].append(c); etape(f"memoire {m} {i + 1} sur {len(jobs)}")
    med = lambda l: round(float(np.median(l)), 1)
    out["minutes_memoire"] = round((time.time() - t1) / 60, 1)
    out["memoire"] = {m: {"sources_mediane": med([c["sources"] for c in l]), "sons_mediane": med([c["sons"] for c in l]), "mo_mediane": med([c["octets"] / 1e6 for c in l]), "secondes_par_fichier": med([c["s"] for c in l]),
                          "passages": sum(c["passages"] for c in l), "classes": dict(sum((Counter(c["classes"]) for c in l), Counter())), "fichiers_sans_memoire": sum(not c["sons"] for c in l)} for m, l in mem.items()}
    save(); P = plis(S); (W / "donnees.pkl").write_bytes(pickle.dumps((S, L, P, set(mem)))); res = {}
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        for i, (k, o) in enumerate(pool.map(pli, range(K))):
            res[k] = o; etape(f"plis {i + 1} sur {K}")
    priv = Path(os.environ["PRIVE_DIR"]); priv.mkdir(parents=True, exist_ok=True); cas = {"cas": {}, "frontieres": {}}; out["vues"] = {}
    for v in VUES:
        out["vues"][v] = {}; lus = {}
        for nom in COLONNES:
            if (v, nom) not in res[0]["col"]:
                continue
            ext = {i: t for k in res for i, t in res[k]["col"][v, nom][0].items()}; sp = {f: l for k in res for f, l in res[k]["col"][v, nom][1].items()}
            q = par_spans(S, sp); det = detail_f1(S, sp); lus[nom] = (ext, q); cas["frontieres"][f"{v}, {nom}"] = det
            out["vues"][v][nom] = {"extraits": note(S, ext, L[v]), "segments": {"note": note(S, q, L[v]), "frontieres": f1(S, sp), "etats": dict(Counter(d["etat"] for d in det)), "produits": dict(Counter(a[2] for l in sp.values() for a in l)), "sous_1s": sum(a[1] - a[0] < 1000 for l in sp.values() for a in l)}}
        cas["cas"][v] = [{"id": s["id"], "fichier": s["file"], "debut_ms": s["start_ms"], "fin_ms": s["end_ms"], "classe": s["class"], "voix_sur_musique": s["overlap_music_speech"],
                          **{c: {"extrait": [e[s["id"]][0], e[s["id"]][1], round(e[s["id"]][2], 3)], "segment": [g[s["id"]][0], g[s["id"]][1], g[s["id"]][4], g[s["id"]][5]]} for c, (e, g) in lus.items()}} for s in S if not s["extra"]]
    out["decision"] = decision(out["vues"]["neuf"])
    ecrire = lambda nom, d: (priv / nom).write_text(json.dumps(d, ensure_ascii=False, separators=(",", ":")))
    ecrire("modele-cas.json", cas)
    for v, nom in res[0]["notes"]:
        ecrire(f"modele-notes-{v}-{nom.replace(' ', '')}.json", {"colonnes": ["debut_ms", "fin_ms", "source", "repete", *res[0]["classes"], "drapeau"], "seuils": {f: res[k]["seuil"] for f, k in P.items()}, "fichiers": {f: l for k in res for f, l in res[k]["notes"][v, nom].items()}})
    out["mo_prives"] = {p.stem.removeprefix("modele-"): round(p.stat().st_size / 1e6, 2) for p in sorted(priv.iterdir())}
    out["termine"] = True; save()


if __name__ == "__main__":
    main()
