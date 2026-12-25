"""Audit chiffré, entraînement seul, mêmes plis que la référence. audit.py <variante> ; chiffres agrégés seulement."""
import json, os, sys, time
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
import multiprocessing as mp
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
from commun import *
sys.path.insert(0, str(ROOT / "api/src"))
from antenly_api.eval import boundaries
from antenly_api.segmentation import classifier, segmenter

VAR = sys.argv[1]  # filtre | ina | repli
NUL = "/nul/archive.csv"
N = np.arange(-63, 64)
FIR = (np.sinc(N * 0.475) * 0.475 * np.blackman(127)).astype(np.float32); FIR /= FIR.sum()
BRUT = segmenter.to_8k


def filtre(p):
    return np.ascontiguousarray(np.convolve(p, FIR, "same")[::2], dtype=np.float32)


def analyse(f, v):
    p = CORPUS / f
    segmenter.to_8k = filtre if v == "filtre" else BRUT
    if v in ("actuel", "filtre"):
        a = segmenter.analyse_file(p, with_repetitions=False, file_name=f); assert a.from_timeline
    else:  # fichier absent de l'archive, comme un audio neuf
        a = segmenter.analyse_file(p, with_repetitions=True, file_name=f, archive_path=NUL)
        assert a.from_timeline == (v == "ina"), "chemin inattendu"
    return a


def un(job):
    f, segs = job; out = {}
    for v in ("actuel", VAR):
        t = time.time(); a = analyse(f, v)
        lab = [a.window_summary(s["start_ms"], s["end_ms"]) for s in segs]
        out[v] = {"x": [a.classification_features(s["start_ms"], s["end_ms"]) for s in segs],
                  "brut": [q[0].value for q in lab], "drap": [bool(q[1]) for q in lab],
                  "bornes": sorted({b.start_ms for b in a.spans} | {b.end_ms for b in a.spans}),
                  "spans": dict(Counter(b.label.value for b in a.spans)), "s": time.time() - t, "audio": a.duration_ms / 1000}
    return f, [s["id"] for s in segs], out


def tx(k, n):
    if not n:
        return [k, n, None]
    p, z = k / n, 1.96
    d = 1 + z * z / n; m = (p + z * z / (2 * n)) / d; h = z * ((p * (1 - p) / n + z * z / (4 * n * n)) ** 0.5) / d
    return [k, n, round(100 * p, 1), [round(100 * (m - h), 1), round(100 * (m + h), 1)]]


def note(S, lab, drap):
    """Classe (4 classes officielles), devenir de `autre`, et drapeau avec ses fausses alertes."""
    o = [s for s in S if not s["extra"]]; prd = [s for s in o if s["class"] in PRD]
    ok = lambda L: sum(lab[s["id"]] == s["class"] for s in L)
    st = {q: [s for s in prd if s["station"] == q] for q in sorted({s["station"] for s in prd})}
    er = {q: tx(len(L) - ok(L), len(L))[:3] for q, L in st.items()}
    r = {"global": tx(ok(prd), len(prd)), "rappel": {c: tx(ok(L), len(L)) for c in PRD for L in [[s for s in prd if s["class"] == c]]},
         "erreur_station": er, "ecart_stations_pts": round(max(v[2] for v in er.values()) - min(v[2] for v in er.values()), 1),
         "autre_devient": dict(Counter(lab[s["id"]] for s in o if s["class"] == "autre")),
         "autre_devient_avec_ajouts": dict(Counter(lab[s["id"]] for s in S if s["class"] == "autre")),
         "silence_devient": dict(Counter(lab[s["id"]] for s in o if s["class"] == "silence"))}
    for nom, pool in (("drapeau", o), ("drapeau_avec_ajouts", S)):
        L = [s for s in pool if type(s["overlap_music_speech"]) is bool]
        vrai = [s for s in L if s["overlap_music_speech"]]; faux = [s for s in L if not s["overlap_music_speech"]]; leve = [s for s in L if drap[s["id"]]]
        r[nom] = {"rappel": tx(sum(drap[s["id"]] for s in vrai), len(vrai)), "precision": tx(sum(s["overlap_music_speech"] for s in leve), len(leve)),
                  "fausses_alertes": tx(sum(drap[s["id"]] for s in faux), len(faux)),
                  "fausses_alertes_par_classe": {c: tx(sum(drap[s["id"]] for s in faux if s["class"] == c), sum(s["class"] == c for s in faux))[:3] for c in CLASSES}}
    return r


def cv(S, Xt, Xv, ajouts, anc=None):
    """Apprend sur les traits Xt des autres plis, prédit sur les traits Xv du pli tenu à l'écart."""
    pli = plis(S); lab, drap = {}, {}
    for k in range(K):
        tr = sorted((s for s in S if pli[s["file"]] != k and (ajouts or not s["extra"])), key=lambda s: cle(s["file"]))
        va = [s for s in S if pli[s["file"]] == k]
        it = [{"features": Xt[s["id"]], "file": s["file"], "station": s["station"], "class": (anc or {}).get(s["id"], s)["class"], "overlap": (anc or {}).get(s["id"], s)["overlap_music_speech"]} for s in tr]
        noms = sorted({s["station"] for s in tr})
        fit = classifier._fit_models(it, station_names=noms, seed=SEED)
        art = classifier._build_artifact(it, seed=SEED, fit=fit)
        for s, p in zip(va, classifier.predict_artifact_batch(art, np.stack([Xv[s["id"]] for s in va]), [s["station"] for s in va])):
            lab[s["id"]] = p["predicted_class"]; drap[s["id"]] = p["overlap_music_speech"]
    return note(S, lab, drap)


def main():
    n = garde(); S = segments(); par = defaultdict(list)
    for s in S:
        par[s["file"]].append(s)
    t = time.time(); R = {}; pannes = Counter()
    with ProcessPoolExecutor(4, mp_context=mp.get_context("spawn" if VAR == "ina" else "fork")) as pool:
        fu = {f: pool.submit(un, (f, L)) for f, L in sorted(par.items())}
        for i, (f, q) in enumerate(fu.items()):
            try:
                R[f] = q.result()
            except Exception as e:
                pannes[type(e).__name__] += 1
            Path("/tmp/etape").write_text(f"fichiers {i + 1} sur {len(fu)} pannes {sum(pannes.values())}")
    S = [s for s in S if s["file"] in R]
    out = {"variante": VAR, "fichiers_presents": n, "fichiers_analyses": len(R), "pannes": dict(pannes), "segments": len(S), "minutes_analyse": round((time.time() - t) / 60, 1)}
    D = {}
    for v in ("actuel", VAR):
        X, br, dr = {}, {}, {}
        for f, ids, o in R.values():
            for i, x, b, d in zip(ids, o[v]["x"], o[v]["brut"], o[v]["drap"]):
                X[i] = np.array(x, np.float64); br[i] = b; dr[i] = d
        D[v] = X
        c = Counter()
        for *_, o in R.values():
            c.update(o[v]["spans"])
        m = [{**s, "status": "reviewed"} for s in S if not s["extra"]]
        b = boundaries.boundary_f1_from_manifest(m, {f: o[v]["bornes"] for f, _, o in R.values()}, 2000)
        out[v] = {"sortie_directe_sans_classifieur": note(S, br, dr), "segments_produits": dict(c),
                  "frontieres": {k: b[k] for k in ("predicted", "annotated", "matched", "precision", "recall", "f1", "files_measured") if k in b},
                  "fois_temps_reel": round(sum(o[v]["audio"] for *_, o in R.values()) / sum(o[v]["s"] for *_, o in R.values()), 1)}
    (RES / f"audit-{VAR}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
    A, V = D["actuel"], D[VAR]
    out["classifieur"] = {"appris actuel, mesuré actuel": cv(S, A, A, False), "appris actuel + lots, mesuré actuel": cv(S, A, A, True),
                          f"appris actuel, mesuré {VAR}": cv(S, A, V, False), f"appris {VAR}, mesuré {VAR}": cv(S, V, V, False)}
    anc = os.environ.get("ANCIEN")
    if anc:
        import subprocess
        j = json.loads(subprocess.run(["git", "-C", str(ROOT), "show", anc + ":data/annotation/fr04-lots/manifest-review-750-r2.json"], capture_output=True, text=True, check=True).stdout)["segments"]
        E = {s["id"]: s for s in j if any(s["id"] == t["id"] for t in S)}
        SA = [{**s, "class": E.get(s["id"], s)["class"], "overlap_music_speech": E.get(s["id"], s)["overlap_music_speech"]} for s in S]
        out["etiquettes_changees"] = sum(a["class"] != b["class"] for a, b in zip(S, SA))
        out["classifieur"]["anciennes étiquettes partout"] = cv(SA, A, A, False)
        out["classifieur"]["appris anciennes, mesuré nouvelles"] = cv(S, A, A, False, E)
    out["termine"] = True
    (RES / f"audit-{VAR}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
