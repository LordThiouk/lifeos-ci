"""Mesures hors pli, fichiers d'entraînement seuls : chaque fichier est traité comme un audio neuf
et jugé par un modèle qui ne l'a pas appris (5 plis par fichier, fonction d'ajustement du produit).
A. ISC-8 : passages `autre` courts manqués, rôle du lissage, 2e passe sur fenêtres de 2 ou 3 s.
B. ISC-10 : drapeau par tranches de 10, 5 ou 3 s, balayage du seuil.
C. ISC-5 : changements de bloc inventés ou ratés, par paire de classes.
Rien n'est modifié dans le dépôt cible. Sortie : chiffres agrégés seulement."""
import json, multiprocessing as mp, os, pickle, subprocess, sys, tempfile
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from dataclasses import replace
from itertools import pairwise
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
from commun import CORPUS, LOTS, RES, ROOT, SEED, W, K, garde, plis, segments
sys.path.insert(0, str(ROOT / "api/src"))
from antenly_api.annotation.models import ClassLabel
from antenly_api.eval import boundaries
from antenly_api.segmentation import classifier, segmenter
from antenly_api.segmentation.blocks import Piece, build_blocks
from antenly_api.segmentation.boundary_smoothing import SmoothingParams

SR, COTE_S, DUREES, COURT_MS = 16000, 30, (2, 5, 9), 9500
FENETRES = (2000, 3000)
REGLES = ("classe", 0.3, 0.2, 0.1)  # fenêtre retenue : dite autre, ou probabilité autre >= t
VARIANTES = [f"{f // 1000}s_{r}" for f in FENETRES for r in REGLES]
TRANCHES = (10000, 5000, 3000)
SEUILS = [round(0.30 + 0.05 * i, 2) for i in range(13)]
CLASSES = ("parole", "musique", "pub", "jingle", "silence", "autre")
COEURS = int(os.environ.get("COEURS", "4"))
etape = lambda m: Path("/tmp/etape").write_text(m)

_probs = []
_DECIDE = classifier._decide


def _decide(artifact, probs, score, features, ina_autre=None):
    _probs.append(float(probs[list(artifact["class_model"]["classes"]).index("autre")]))
    return _DECIDE(artifact, probs, score, features, ina_autre)


classifier._decide = _decide


def analyser(path, nom, station):
    """Analyse d'un audio neuf, avant le classifieur."""
    return segmenter.analyse_file(path, classify=False, with_yamnet=True, station=station,
                                  file_name=nom, archive_path="/nul/a.csv")


def produit(a, art, station):
    """La chaîne du produit après l'analyse."""
    spans = segmenter.keep_audible_as_autre(classifier.classify_spans(a, art, station=station), a.rms)
    return [(s.start_ms, s.end_ms, s.label.value) for s in spans]


def sans_lissage(a):
    nu = SmoothingParams(0, 0, 0)
    return replace(a, smoothing=nu, spans=segmenter._segment_timeline(
        a.timeline, a.speech, a.music, a.low_ratio, a.duration_ms, nu))


def audible(a, debut, fin):
    x = a.rms[debut // 20: round(fin / 20)]
    return len(x) and 10 * np.log10(np.mean(np.square(x, dtype=np.float64)) + 1e-18) >= segmenter.AUDIBLE_DB


def union(intervalles):
    out = []
    for a, b in sorted((int(x), int(y)) for x, y in intervalles):
        if out and a <= out[-1][1]:
            out[-1][1] = max(out[-1][1], b)
        else:
            out.append([a, b])
    return out


def seconde_passe(a, art, station):
    """{variante: intervalles `autre`} trouvés par des fenêtres courtes glissantes (pas 1 s)."""
    out = {}
    for f in FENETRES:
        fen = [(t, min(t + f, a.duration_ms)) for t in range(0, max(1, a.duration_ms - f + 1000), 1000)]
        fen = [(x, y) for x, y in fen if y - x >= 500 and audible(a, x, y)]
        _probs.clear()
        v = classifier.classify_windows(a, art, fen, station=station)
        assert len(_probs) == len(v), "décisions et fenêtres désalignées"
        for r in REGLES:
            out[f"{f // 1000}s_{r}"] = union(
                w for w, q, p in zip(fen, v, _probs)
                if q["predicted_class"] == "autre" or (r != "classe" and p >= r))
    return out


def couvert(intervalles, debut, fin):
    return sum(max(0, min(b, fin) - max(a, debut)) for a, b in intervalles) / max(1, fin - debut)


def de(spans, classe):
    return [(a, b) for a, b, c in spans if c == classe]


def notes_drapeau(a, art, station):
    """{tranche: [(début, fin, note)]} : mêmes découpes que `classify_spans`."""
    b = classifier._drop_refused_repeats(a, art, station)
    out = {}
    for ms in TRANCHES:
        fen = []
        for s in b.spans:
            if s.label is ClassLabel.SILENCE:
                continue
            fen += ([(s.start_ms, s.end_ms)] if b.is_repeated(s.start_ms, s.end_ms)
                    else classifier._slices(s.start_ms, s.end_ms, ms))
        v = classifier.classify_windows(b, art, fen, station=station)
        out[ms] = [(x, y, q["overlap_score"]) for (x, y), q in zip(fen, v)]
    return out


def un(job):
    f, segs = job
    a = analyser(CORPUS / f, f, segs[0]["station"])
    lignes = [{"id": s["id"], "station": s["station"],
               "classifier_features": [float(v) for v in a.classification_features(s["start_ms"], s["end_ms"])],
               "yamnet_features": a.yamnet.window(s["start_ms"], s["end_ms"]).astype(float).tolist(),
               "voice_music_features": a.yamnet.voice_music(s["start_ms"], s["end_ms"]).tolist(),
               "ina_autre_share": a.ina_autre_share(s["start_ms"], s["end_ms"])} for s in segs]
    (W / f"a-{f.split('/')[-1]}.pkl").write_bytes(pickle.dumps(a))
    return lignes, a.duration_ms


def ajuster(lignes):
    pay = {"predictions": lignes}
    return classifier.fit_artifact(pay, LOTS / "manifest-review-750-r2.json",
                                   extra=(pay, LOTS / "train-extra/manifest-train-extra.json"))


def modele(k):
    return classifier.load_model(W / f"modele-{k}.json")


def juger(job):
    f, station, k = job
    a = pickle.loads((W / f"a-{f.split('/')[-1]}.pkl").read_bytes())
    art = modele(k)
    return f, {"spans": produit(a, art, station), "passe": seconde_passe(a, art, station),
               "drapeau": notes_drapeau(a, art, station), "seuil": float(art["overlap"]["threshold"])}


def extrait(s):
    pcm = segmenter.decode_16k(CORPUS / s["file"], start_s=s["start_ms"] / 1000,
                               dur_s=(s["end_ms"] - s["start_ms"]) / 1000)
    return np.asarray(pcm, dtype=np.float32)


def longueur(x, secondes):
    n = secondes * SR
    return np.tile(x, int(np.ceil(n / len(x))))[:n]


def injection(job):
    numero, hote, autre, secondes, k = job
    milieu = ((np.random.default_rng(secondes).standard_normal(secondes * SR) * 0.1).astype(np.float32)
              if autre is None else longueur(extrait(autre), secondes))
    bord = longueur(extrait(hote), COTE_S)
    x = np.concatenate([bord, milieu, bord])
    brut = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "essai.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1",
                        "-i", "-", str(p)], input=brut, check=True)
        a = analyser(p, "essai.wav", hote["station"])
    art = modele(k)
    debut, fin = COTE_S * 1000, (COTE_S + secondes) * 1000
    passe = seconde_passe(a, art, hote["station"])
    out = {"source": "bruit_blanc" if autre is None else "autre_reel", "numero": numero,
           "hote": hote["class"], "secondes": secondes}
    for nom, an in (("actuel", a), ("sans_lissage", sans_lissage(a))):
        spans = produit(an, art, hote["station"])
        out[nom] = {"vu": couvert(de(spans, "autre"), debut, fin) >= 0.5,
                    "isole": any(abs(s.start_ms - debut) <= 1000 and abs(s.end_ms - fin) <= 1000 for s in an.spans),
                    "dit": max(CLASSES, key=lambda c: couvert(de(spans, c), debut, fin))}
    base = de(produit(a, art, hote["station"]), "autre")
    out["passe"] = {v: couvert(union([*base, *passe[v]]), debut, fin) >= 0.5 for v in VARIANTES}
    return out


def pieces(spans, debut, fin, autre=()):
    """Passages de [debut, fin), sans trou ; `autre` (facultatif) repeint ces intervalles."""
    bornes = sorted({debut, fin} | {t for a, b, _ in spans for t in (a, b) if debut < t < fin}
                    | {t for a, b in autre for t in (a, b) if debut < t < fin})
    out = []
    for a, b in pairwise(bornes):
        m = (a + b) / 2
        c = "autre" if any(x <= m < y for x, y in autre) else next(
            (c for x, y, c in spans if x <= m < y), out[-1].label.value if out else spans[-1][2])
        if out and out[-1].label.value == c:
            out[-1] = replace(out[-1], end_ms=b)
        else:
            out.append(Piece(a, b, ClassLabel(c)))
    return out


def isc8(S, R, essais):
    table = {}
    for source in ("autre_reel", "bruit_blanc"):
        for d in DUREES:
            q = [e for e in essais if (e["source"], e["secondes"]) == (source, d)]
            if not q:
                continue
            rates = [e for e in q if not e["actuel"]["vu"]]
            table[f"{source}, {d} s"] = {
                "essais": len(q), "vus_actuel": len(q) - len(rates),
                "vus_sans_lissage": sum(e["sans_lissage"]["vu"] for e in q),
                "manques_isoles_dans_un_segment_a_part": sum(e["actuel"]["isole"] for e in rates),
                "manques_isoles_sans_lissage": sum(e["sans_lissage"]["isole"] for e in rates),
                "manques_classe_dite": dict(Counter(e["actuel"]["dit"] for e in rates)),
                "vus_avec_2e_passe": {v: sum(e["passe"][v] for e in q) for v in VARIANTES}}
    courts = [s for s in S if s["class"] == "autre" and 1000 <= s["end_ms"] - s["start_ms"] < COURT_MS]
    reels = {"passages": len(courts), "vus_actuel": sum(
        couvert(de(R[s["file"]]["spans"], "autre"), s["start_ms"], s["end_ms"]) >= 0.5 for s in courts)}
    reels["vus_avec_2e_passe"] = {v: sum(couvert(union([*de(R[s["file"]]["spans"], "autre"), *R[s["file"]]["passe"][v]]),
                                                 s["start_ms"], s["end_ms"]) >= 0.5 for s in courts) for v in VARIANTES}
    heures = sum(s["end_ms"] - s["start_ms"] for s in S if s["class"] != "autre") / 3_600_000
    cout = {}
    for v in ["actuel", *VARIANTES]:
        c, faux = Counter(), 0
        for s in S:
            r, a, b, k = R[s["file"]], s["start_ms"], s["end_ms"], s["class"]
            ev = [] if v == "actuel" else r["passe"][v]
            if k != "autre":
                dedans = [(max(x, a), min(y, b)) for x, y in ev if y > a and x < b]
                c["ms_non_autre"] += b - a
                c["ms_couvertes"] += sum(y - x for x, y in dedans)
                faux += len(dedans)
            if k in ("parole", "musique"):
                c[f"{k}_ms"] += b - a
                for nom, peint in (("evenement_seul", []), ("ecrase_la_classe", ev)):
                    blocs = build_blocks(pieces(r["spans"], 0, r["spans"][-1][1], peint))[0]
                    c[f"{k}_{nom}"] += couvert([(p.start_ms, p.end_ms) for p in blocs if p.label.value == k], a, b) * (b - a)
        cout[v] = {"part_autre_a_tort_pct": round(100 * c["ms_couvertes"] / c["ms_non_autre"], 2),
                   "evenements_a_tort_par_heure": round(faux / heures, 1),
                   **{f"{k}_justes_{n}_pct": round(100 * c[f"{k}_{n}"] / c[f"{k}_ms"], 2)
                      for k in ("parole", "musique") for n in ("evenement_seul", "ecrase_la_classe")}}
    return {"injections": table, "passages_reels_courts": reels, "cout_2e_passe": cout}


def isc10(S, R):
    q = [s for s in S if type(s["overlap_music_speech"]) is bool]
    out = {"segments_etiquetes": len(q), "vrais": sum(s["overlap_music_speech"] for s in q)}

    def mesurer(ms, seuil, par_classe=False):
        c = Counter()
        for s in q:
            r = R[s["file"]]
            t = r["seuil"] if seuil is None else seuil
            leve = union((x, y) for x, y, n in r["drapeau"][ms] if n >= t)
            a, b, vrai = s["start_ms"], s["end_ms"], s["overlap_music_speech"]
            fen = [(x, x + 3000) for x in range(a, b - 2999, 3000)]
            for x, y in fen:  # comme l'écoute : fenêtre de 3 s, drapeau majoritaire
                c[(vrai, "f")] += 1
                c[(vrai, "f", "leve")] += couvert(leve, x, y) > 0.5
                if par_classe:
                    c[("classe", s["class"], vrai)] += 1
                    c[("classe", s["class"], vrai, "leve")] += couvert(leve, x, y) > 0.5
            c[(vrai, "s")] += 1
            c[(vrai, "s", "leve")] += couvert(leve, a, b) >= 0.5
        t = lambda v, u: [c[(v, u, "leve")], c[(v, u)]]
        res = {"fenetres_3s": {"rappel": t(True, "f"), "fausses_alertes": t(False, "f")},
               "segments": {"rappel": t(True, "s"), "fausses_alertes": t(False, "s")}}
        if par_classe:
            res["fenetres_3s_par_classe"] = {k: {"rappel": [c[("classe", k, True, "leve")], c[("classe", k, True)]],
                                                 "fausses_alertes": [c[("classe", k, False, "leve")], c[("classe", k, False)]]}
                                             for k in CLASSES if c[("classe", k, True)] + c[("classe", k, False)]}
        return res
    for ms in TRANCHES:
        out[f"tranches_{ms // 1000}s"] = {"seuil_actuel": mesurer(ms, None, True),
                                          "balayage": {str(t): mesurer(ms, t)["fenetres_3s"] for t in SEUILS}}
    return out


def isc5(S, R):
    m = [{**s, "status": "reviewed"} for s in S if not s["extra"]]
    zones = boundaries.annotated_intervals(m)
    c, inventes, rates, justes, contexte = Counter(), Counter(), Counter(), Counter(), Counter()
    for f, zs in zones.items():
        for debut, fin in zs:
            vrai = [(s["start_ms"], s["end_ms"], s["class"]) for s in m
                    if s["file"] == f and s["start_ms"] >= debut and s["end_ms"] <= fin]
            cotes = []
            for spans in (R[f]["spans"], vrai):
                blocs = build_blocks(pieces(spans, debut, fin))[0]
                cotes.append({b.start_ms: f"{a.label.value}>{b.label.value}" for a, b in pairwise(blocs) if a.label is not b.label})
            pred, ann = cotes
            q = boundaries.match_boundaries(list(pred), list(ann), 2000)["matches"]
            trouves_p, trouves_a = {x["predicted_ms"] for x in q}, {x["annotated_ms"] for x in q}
            c.update(predits=len(pred), annotes=len(ann), apparies=len(q), intervalles=1, ms=fin - debut)
            justes.update(pred[t] for t in trouves_p)
            rates.update(v for t, v in ann.items() if t not in trouves_a)
            for t, v in pred.items():
                if t in trouves_p:
                    continue
                inventes[v] += 1
                brut = any(abs(t - x[0]) <= 2000 and x[0] > debut for x in vrai)
                ici = next((x[2] for x in vrai if x[0] <= t < x[1]), "hors")
                contexte[f"{v} | annote {ici}" + (", coupe annotee a 2 s" if brut else "")] += 1
    return {"compte": {k: c[k] for k in ("predits", "annotes", "apparies", "intervalles")},
            "heures": round(c["ms"] / 3_600_000, 2), "apparies_par_paire": dict(justes.most_common()),
            "inventes_par_paire": dict(inventes.most_common()), "rates_par_paire": dict(rates.most_common()),
            "inventes_selon_annotation": dict(contexte.most_common(30))}


def main():
    garde()
    W.mkdir(parents=True, exist_ok=True)
    RES.mkdir(parents=True, exist_ok=True)
    S = [s for s in segments() if (CORPUS / s["file"]).is_file()]
    par = {}
    for s in S:
        par.setdefault(s["file"], []).append(s)
    P = plis(S)
    out = {"fichiers": len(par), "segments": len(S)}
    save = lambda: (RES / "etape1.json").write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")))
    ctx = mp.get_context("spawn")
    pool = lambda: ProcessPoolExecutor(COEURS, mp_context=ctx)

    lignes, durees = {}, []
    with pool() as p:
        for i, (l, d) in enumerate(p.map(un, sorted(par.items()))):
            lignes.update({x["id"]: x for x in l})
            durees.append(d)
            etape(f"analyse {i + 1} sur {len(par)}")
    out["heures_audio"] = round(sum(durees) / 3_600_000, 2)

    etape("ajustement")
    for k in [*range(K), "tout"]:
        art = ajuster([lignes[s["id"]] for s in S if P[s["file"]] != k])
        classifier.save_model(art, W / f"modele-{k}.json")
        if k == "tout":  # contrôle : le même ajustement doit retrouver le modèle livré
            livre = segmenter.shipped_model()
            resume = lambda m: {"seuil_drapeau": m["overlap"]["threshold"], "garde_autre": m["autre_guard"]["threshold"],
                                "segments": m["training"]["segments"]}
            out["controle_modele_livre"] = {"refait": resume(art), "livre": resume(segmenter.shipped_model())}
    save()

    R = {}
    with pool() as p:
        for i, (f, r) in enumerate(p.map(juger, [(f, q[0]["station"], P[f]) for f, q in sorted(par.items())])):
            R[f] = r
            etape(f"jugement {i + 1} sur {len(par)}")
    for nom, fn in (("isc10", isc10), ("isc5", isc5)):
        etape(nom)
        out[nom] = fn(S, R)
        save()

    autres = sorted((s for s in S if s["class"] == "autre" and s["end_ms"] - s["start_ms"] >= 1000
                     and audible_extrait(s)), key=lambda s: s["id"])
    jobs, vus = [], set()
    for n, a in enumerate(autres):  # hôte et extrait du même pli : le modèle ne connaît aucun des deux
        k = P[a["file"]]
        for classe in ("parole", "musique"):
            q = [s for s in S if s["class"] == classe and P[s["file"]] == k]
            if not q:
                continue
            hote = max(q, key=lambda s: (s["station"] == a["station"], s["end_ms"] - s["start_ms"], s["id"]))
            for d in DUREES:
                jobs.append((n, hote, a, d, k))
                if (hote["id"], d) not in vus:
                    vus.add((hote["id"], d))
                    jobs.append((None, hote, None, d, k))
    out["extraits_autre_distincts"] = len(autres)
    essais = []
    with pool() as p:
        for i, r in enumerate(p.map(injection, jobs)):
            essais.append(r)
            etape(f"injection {i + 1} sur {len(jobs)}")
    etape("isc8")
    out["isc8"] = isc8(S, R, essais)
    out["termine"] = True
    save()


def audible_extrait(s):
    rms, _flat, _low = segmenter.frame_stats(segmenter.to_8k(extrait(s)))
    return 10 * np.log10(np.mean(np.square(rms, dtype=np.float64)) + 1e-18) >= segmenter.AUDIBLE_DB


if __name__ == "__main__":
    main()
