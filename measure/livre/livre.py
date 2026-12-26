"""Post-traitement comparé en validation croisée, entraînement seul. Chiffres agrégés ; la liste des cas part vers le dépôt privé."""
import json, os, pickle, sys, time
from dataclasses import replace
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
                          "yamnet_features": a.yamnet.window(s["start_ms"], s["end_ms"]).astype(float).tolist(),
                          "voice_music_features": a.yamnet.voice_music(s["start_ms"], s["end_ms"]).tolist(), "ina_autre_share": a.ina_autre_share(s["start_ms"], s["end_ms"])} for s in segs]
            with open(W / f"{v}-{cle(f)}.pkl", "wb") as h:
                pickle.dump(a, h)
    finally:
        segmenter.yamnet.analyse = vrai
    return f, lignes, sec, a.duration_ms / 1000


def item(s, l, neuf, avant):
    drap = avant.get(s["id"], s["overlap_music_speech"]) if avant is not None else s["overlap_music_speech"]
    return {"features": np.array(l["classifier_features"]), "yamnet": np.array(l["yamnet_features"]), "duo": np.array(l["voice_music_features"]) if neuf else None,
            "file": s["file"], "station": s["station"], "class": s["class"], "overlap": drap}


COUPES = {"avant": False, "apres": True}  # sans ou avec le correctif des répétitions refusées
RETIRE = classifier._drop_refused_repeats


def pli(k):
    """Un pli : apprend ailleurs, puis applique chaque post-traitement aux fichiers du pli."""
    S, L, P = pickle.loads((W / "donnees.pkl").read_bytes())
    tr = [s for s in S if P[s["file"]] != k]; va = [s for s in S if P[s["file"]] == k]
    it = [item(s, L[v][s["id"]], True, None) for s in tr for v in VUES]
    art = classifier._build_artifact(it, seed=SEED, fit=classifier._fit_models(it, station_names=sorted({s["station"] for s in tr}), seed=SEED))
    seuil = art["overlap"]["threshold"]
    out = {"reglages": {"entrees": art["overlap"]["inputs"], "seuil": seuil, "garde": art["autre_guard"]}}
    for v in VUES:
        R = [L[v][s["id"]] for s in va]; col = lambda n: np.array([x[n] for x in R])
        A = (col("classifier_features"), [s["station"] for s in va], col("yamnet_features"), col("voice_music_features"))
        pr = classifier.predict_artifact_batch(art, *A, col("ina_autre_share").tolist()); sans = classifier.predict_artifact_batch({**art, "autre_guard": {}}, *A, None)
        o = out[v] = {"extraits": {s["id"]: (p["predicted_class"], p["overlap_music_speech"], p["overlap_score"], q["predicted_class"]) for s, p, q in zip(va, pr, sans)},
                      "spans": {n: {} for n in COUPES}, "scores": {}, "timeline": {}, "repetitions": {}}
        for f in sorted({s["file"] for s in va}):
            a = pickle.loads((W / f"{v}-{cle(f)}.pkl").read_bytes()); st = next(s["station"] for s in va if s["file"] == f)
            for n, corrige in COUPES.items():
                classifier._drop_refused_repeats = RETIRE if corrige else (lambda x, *_: x)
                o["spans"][n][f] = [(b.start_ms, b.end_ms, b.label.value, b.overlap_music_speech) for b in classifier.classify_spans(a, art, station=st)]
            classifier._drop_refused_repeats = RETIRE
            apres = RETIRE(a, art, st); rep = lambda x: [b for b in x.timeline if b.source == "repeat"]
            o["repetitions"][f] = {"posees": dict(Counter(b.label.value for b in rep(a))), "gardees": dict(Counter(b.label.value for b in rep(apres)))}
            ici = [s for s in va if s["file"] == f]
            touche = [b for x in ((a,) if apres is a else (a, apres)) for b in x.spans if any(b.start_ms < s["end_ms"] and b.end_ms > s["start_ms"] for s in ici)]
            # Notes du drapeau autour des extraits : segment entier, puis tranches de 5 s et 10 s.
            fen = [(b.start_ms, b.end_ms) for b in touche]
            for b in touche:
                for ms in (5000, 10000):
                    fen += [q for q in classifier._slices(b.start_ms, b.end_ms, ms) if any(q[0] < s["end_ms"] and q[1] > s["start_ms"] for s in ici)]
            fen = sorted(set(fen))
            o["scores"][f] = [[*q, r["predicted_class"], round(r["overlap_score"], 3)] for q, r in zip(fen, classifier.classify_windows(a, art, fen, station=st))]
            o["timeline"][f] = {"avant_modele": [[b.start_ms, b.end_ms, b.label.value] for b in touche if b in set(a.spans)], "avant_modele_corrige": [[b.start_ms, b.end_ms, b.label.value] for b in apres.spans if any(b.start_ms < s["end_ms"] and b.end_ms > s["start_ms"] for s in ici)], "repetitions_gardees": [[b.start_ms, b.end_ms, b.label.value] for b in rep(apres) if any(b.start_ms < s["end_ms"] and b.end_ms > s["start_ms"] for s in ici)],
                                "ina": [[b.start_ms, b.end_ms, b.label.value] for b in a.ina_layer if any(b.start_ms < s["end_ms"] + 5000 and b.end_ms > s["start_ms"] - 5000 for s in ici)],
                                "repetitions": [[b.start_ms, b.end_ms, b.label.value] for b in a.timeline if b.source == "repeat" and any(b.start_ms < s["end_ms"] + 5000 and b.end_ms > s["start_ms"] - 5000 for s in ici)]}
    return k, out


def aire(v, q):
    v, q = np.array(v), np.array(q); a, b = q[v], q[~v]
    return round(float(((a[:, None] > b).sum() + 0.5 * (a[:, None] == b).sum()) / (len(a) * len(b))), 3) if len(a) and len(b) else None


def note(S, r, X=None):
    n = audit.note(S, {i: t[0] for i, t in r.items()}, {i: t[1] for i, t in r.items()})
    prd = [s for s in S if not s["extra"] and s["class"] in PRD]
    n["global_sans_garde_autre"] = audit.tx(sum(r[s["id"]][3] == s["class"] for s in prd), len(prd))[:3]
    n["autre_devient_sans_garde"] = dict(Counter(r[s["id"]][3] for s in S if s["class"] == "autre"))
    n["garde_autre_a_change"] = sum(t[0] != t[3] for t in r.values())
    n["confusion"] = {c: dict(Counter(r[s["id"]][0] for s in prd if s["class"] == c)) for c in PRD}
    n["precision"] = {c: [sum(r[s["id"]][0] == c == s["class"] for s in S if not s["extra"]), sum(r[s["id"]][0] == c for s in S if not s["extra"])] for c in PRD}
    d = [s for s in S if not s["extra"] and type(s["overlap_music_speech"]) is bool]
    n["drapeau_aire"] = aire([s["overlap_music_speech"] for s in d], [r[s["id"]][2] for s in d])
    taux = lambda q: [sum(r[s["id"]][1] for s in q), len(q), round(100 * sum(r[s["id"]][1] for s in q) / len(q), 1) if q else None]
    mus = [s for s in d if s["class"] == "musique" and not s["overlap_music_speech"]]
    n["musique_fausses_alertes"] = {"toutes": taux(mus), "chant_confirme_a_la_reecoute": taux([s for s in mus if s["id"] in RECOUTE])}
    if X is not None:  # chant et rap d'après YAMNet : une indication, pas une étiquette
        N = yamnet.VOICE_MUSIC_NAMES.index; g = lambda s, c: X[s["id"]]["voice_music_features"][N(c)]
        n["musique_fausses_alertes"] |= {"chant_net_yamnet": taux([s for s in mus if g(s, "sung_mean") >= .2]), "rap_yamnet": taux([s for s in mus if g(s, "rap_mean") >= .1]),
                                         "sans_chant_yamnet": taux([s for s in mus if g(s, "sung_mean") < .2 and g(s, "rap_mean") < .1])}
    n["fausses_alertes_par_station"] = {q: taux([s for s in d if s["station"] == q and not s["overlap_music_speech"]]) for q in sorted({s["station"] for s in d})}
    n["rappel_drapeau_par_classe"] = {c: taux([s for s in d if s["class"] == c and s["overlap_music_speech"]]) for c in PRD}
    par = [s for s in d if s["overlap_music_speech"] and s["class"] == "parole"]
    n["parole_superposee_sans_drapeau"] = [sum(not r[s["id"]][1] for s in par), len(par)]
    return n


def f1(S, sp):
    m = [{**s, "status": "reviewed"} for s in S if not s["extra"]]
    b = boundaries.boundary_f1_from_manifest(m, {f: sorted({l[0][0], l[-1][1]} | {b[0] for a, b in zip(l, l[1:]) if a[2] != b[2]}) for f, l in sp.items()}, 2000)
    return {k: b[k] for k in ("predicted", "annotated", "matched", "precision", "recall", "f1", "files_measured") if k in b}


def bornes(l):
    return sorted({l[0][0], l[-1][1]} | {b[0] for a, b in zip(l, l[1:]) if a[2] != b[2]})


def detail_f1(S, sp):
    """Chaque frontière : trouvée (écart), ratée ou inventée, avec les classes autour. Privé."""
    m = [{**s, "status": "reviewed"} for s in S if not s["extra"]]
    vrai, zone = boundaries.annotated_boundaries(m), boundaries.annotated_intervals(m); out = []
    for f in sorted(vrai):
        if not zone.get(f) or f not in sp:
            continue
        p = boundaries._scoped_predicted(bornes(sp[f]), zone[f]); q = boundaries.match_boundaries(p, vrai[f], 2000)["matches"]
        relu = sorted((s for s in m if s["file"] == f), key=lambda s: s["start_ms"])
        autour = lambda l, t: [next((b[2] for b in l if b[1] == t), None), next((b[2] for b in l if b[0] == t), None)]
        R = [(s["start_ms"], s["end_ms"], s["class"]) for s in relu]
        proche = lambda t, l: min((abs(t - x) for x in l), default=None)
        out += [{"fichier": f, "etat": "trouvee", "annotee_ms": a["annotated_ms"], "predite_ms": a["predicted_ms"], "ecart_ms": a["distance_ms"], "classes_annotees": autour(R, a["annotated_ms"]), "classes_predites": autour(sp[f], a["predicted_ms"])} for a in q]
        out += [{"fichier": f, "etat": "ratee", "annotee_ms": t, "classes_annotees": autour(R, t), "predite_la_plus_proche_ms": proche(t, p)} for t in vrai[f] if t not in {a["annotated_ms"] for a in q}]
        out += [{"fichier": f, "etat": "inventee", "predite_ms": t, "classes_predites": autour(sp[f], t), "relu_autour": [r for r in R if r[0] <= t <= r[1]], "annotee_la_plus_proche_ms": proche(t, vrai[f])} for t in p if t not in {a["predicted_ms"] for a in q}]
    return out


def par_temps(S, sp):
    """Drapeau majoritaire en durée sur l'extrait, au lieu du seul plus long morceau."""
    r = {}
    for s in S:
        w = [(max(0, min(a[1], s["end_ms"]) - max(a[0], s["start_ms"])), a[3]) for a in sp[s["file"]]]
        r[s["id"]] = 2 * sum(t for t, d in w if d) >= sum(t for t, _ in w)
    return r


def drapeau(S, d):
    q = [s for s in S if not s["extra"] and type(s["overlap_music_speech"]) is bool]
    v = [d[s["id"]] for s in q if s["overlap_music_speech"]]; x = [d[s["id"]] for s in q if not s["overlap_music_speech"]]
    return {"rappel": audit.tx(sum(v), len(v)), "fausses_alertes": audit.tx(sum(x), len(x))}


def par_spans(S, sp):
    """Classe et drapeau lus sur les segments réellement produits (recouvrement le plus long)."""
    r = {}
    for s in S:
        g = max(sp[s["file"]], key=lambda a: min(a[1], s["end_ms"]) - max(a[0], s["start_ms"]))
        r[s["id"]] = (g[2], g[3], float(g[3]), g[2], g[0], g[1])
    return r


LOT_V = ROOT / "data/annotation/fr04-lots/relecture-voix-parlee.json"
RECOUTE = {s["id"]: s for s in json.loads(LOT_V.read_text())["segments"]}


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
    res = {}
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        for i, (k, o) in enumerate(pool.map(pli, range(K))):
            res[k] = o; etape(f"plis {i + 1} sur {K}")
    out["reglages"] = [res[k]["reglages"] for k in range(K)]; out["vues"] = {}
    prive = {"cas": {}, "frontieres": {}, "scores": {}, "timeline": {}, "seuils": {f: res[k]["reglages"]["seuil"] for f, k in P.items()}}
    for v in VUES:
        ext = {i: t for k in range(K) for i, t in res[k][v]["extraits"].items()}
        o = out["vues"][v] = {"extraits": note(S, ext, L[v])}
        for nom in ("scores", "timeline"):
            prive[nom][v] = {f: x for k in range(K) for f, x in res[k][v][nom].items()}
        o["repetitions"] = {q: dict(sum((Counter(x[q]) for k in range(K) for x in res[k][v]["repetitions"].values()), Counter())) for q in ("posees", "gardees")}
        lus = {}
        for n in COUPES:
            sp = {f: l for k in range(K) for f, l in res[k][v]["spans"][n].items()}; lus[n] = par_spans(S, sp); temps = par_temps(S, sp)
            det = detail_f1(S, sp); prive["frontieres"][f"{v}, {n}"] = det
            o["segments, " + n] = {"note": note(S, lus[n], L[v]), "drapeau_majoritaire_en_duree": drapeau(S, temps), "frontieres": f1(S, sp), "etats": dict(Counter(d["etat"] for d in det)),
                                   "produits": dict(Counter(a[2] for l in sp.values() for a in l)), "sous_1s": sum(a[1] - a[0] < 1000 for l in sp.values() for a in l), "drapeau_sur_silence": sum(a[2] == "silence" and a[3] for l in sp.values() for a in l)}
            # Pour information : et si le modèle relisait aussi les silences ?
            sc = {(f, q[0], q[1]): q[3] for f, l in prive["scores"][v].items() for q in l}; relu = {}
            for s in S:
                t = lus[n][s["id"]]; relu[s["id"]] = t[1] if t[2] or t[0] != "silence" else sc.get((s["file"], t[4], t[5]), 0.0) >= prive["seuils"][s["file"]]
            o["segments, " + n]["drapeau_si_silence_relu_par_le_modele"] = drapeau(S, relu)
        prive["cas"][v] = [{"id": s["id"], "fichier": s["file"], "debut_ms": s["start_ms"], "fin_ms": s["end_ms"], "classe": s["class"], "voix_sur_musique": s["overlap_music_speech"], "extrait": [ext[s["id"]][0], ext[s["id"]][1], round(ext[s["id"]][2], 3)],
                            **{n: [lus[n][s["id"]][0], lus[n][s["id"]][1], lus[n][s["id"]][4], lus[n][s["id"]][5]] for n in COUPES}} for s in S if not s["extra"]]
        save()
    # Liste nominative : dépôt privé seulement, jamais dans l'artefact public.
    priv = Path(os.environ["PRIVE_DIR"]); priv.mkdir(parents=True, exist_ok=True)
    (priv / "modele-cas.json").write_text(json.dumps(prive, ensure_ascii=False, separators=(",", ":")))
    out["octets_prives"] = (priv / "modele-cas.json").stat().st_size
    out["termine"] = True; save()


if __name__ == "__main__":
    main()
