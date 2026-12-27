"""Diagnostic ISC-8, fichiers d'entraînement seuls : pourquoi un passage `autre` injecté n'est pas
vu, et ce que coûte chaque règle candidate. Chaque audio est analysé une seule fois ; les
variantes rejouent la décision à partir des probabilités gardées. Rien n'est modifié dans le
dépôt cible. Sortie : chiffres agrégés, extraits désignés par un numéro, sans nom ni audio.
Biais connu : le modèle a appris ces fichiers, le coût sur parole/musique est donc sous-estimé."""
import json, multiprocessing as mp, sys, tempfile
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "preuves"))
import preuves as P  # mêmes extraits, mêmes injections et mêmes règles de lecture que la preuve
from commun import CORPUS, RES, ROOT, garde, segments
from antenly_api.annotation.models import ClassLabel
from antenly_api.segmentation import blocks as B, classifier, segmenter

SEUILS = (0.5, 0.3, 0.2, 0.1, 0.05)
# (nom, portée de la garde, seuil, longueur à partir de laquelle un résiduel forme un segment)
VARIANTES = [("actuel", None, None, 10_000), ("tolerance_9500", None, None, 9_500)]
VARIANTES += [(f"garde_musique_{t}", "musique", t, 9_500) for t in SEUILS]
VARIANTES += [(f"garde_toutes_classes_{t}", "toutes", t, 9_500) for t in SEUILS]

_VRAI_SPANS, _VRAI_FENETRES, _VRAI_DECIDE = classifier.classify_spans, classifier.classify_windows, classifier._decide
_VRAI_AUDIBLE = P._REGLE
_vu, _doutes = {}, []


def _decide(artifact, probs, score, features, ina_autre=None):
    classes = list(artifact["class_model"]["classes"])
    out = _VRAI_DECIDE(artifact, probs, score, features, ina_autre)
    _doutes.append({"autre": float(probs[classes.index("autre")]),
                    "ina": max(float(features[classifier._AUTRE_SHARE]), ina_autre or 0.0)})
    return out


def _spans(analysis, artifact, **kw):
    _vu.update(analyse=analysis, modele=artifact, kw=kw, cache={})
    return _VRAI_SPANS(analysis, artifact, **kw)


def _rms(spans, rms):
    _vu["rms"] = rms
    return _VRAI_AUDIBLE(spans, rms)


def _fenetres(portee, seuil):
    def fenetres(analysis, artifact, windows, **kw):
        cle = tuple(windows)
        if cle not in _vu["cache"]:
            _doutes.clear()
            verdicts = _VRAI_FENETRES(analysis, artifact, windows, **kw)
            assert len(_doutes) == len(verdicts), "décisions et fenêtres désalignées"
            _vu["cache"][cle] = (verdicts, list(_doutes))
        verdicts, doutes = _vu["cache"][cle]
        out = [dict(v) for v in verdicts]
        if seuil is not None:
            for v, d in zip(out, doutes):
                if d["autre"] >= seuil and (portee == "toutes" or v["predicted_class"] == "musique"):
                    v["predicted_class"] = "autre"
        return out
    return fenetres


classifier._decide, classifier.classify_spans = _decide, _spans
segmenter.keep_audible_as_autre = _rms


def analyser(path, nom, station):
    """Rend (détail des fenêtres, {variante: passages})."""
    P.pieces_de(path, nom, station)
    out = {}
    for nom_v, portee, seuil, _ in VARIANTES:
        classifier.classify_windows = _fenetres(portee, seuil)
        spans = _VRAI_AUDIBLE(_VRAI_SPANS(_vu["analyse"], _vu["modele"], **_vu["kw"]), _vu["rms"])
        out[nom_v] = [B.Piece(s.start_ms, s.end_ms, s.label) for s in spans]
    classifier.classify_windows = _VRAI_FENETRES
    details = [(a, b, v["predicted_class"], d) for cle, (vs, ds) in _vu["cache"].items()
               for (a, b), v, d in zip(cle, vs, ds)]
    return details, out


def blocs_de(rows, residuel):
    B.RESIDUAL_SEGMENT_MS = residuel
    try:
        return B.build_blocks(rows)
    finally:
        B.RESIDUAL_SEGMENT_MS = 10_000


def injection(job):
    lot, numero, hote, autre, source, secondes = job
    milieu = ((np.random.default_rng(secondes).standard_normal(secondes * P.SR) * 0.1).astype(np.float32)
              if source == "bruit_blanc" else P.longueur(P.extrait(autre), secondes))
    bord = P.extrait(hote)
    x = np.concatenate([P.longueur(bord, P.COTE_S), milieu, P.longueur(bord, P.COTE_S)])
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "essai.wav"
        P.ecrire(p, x)
        details, par_variante = analyser(p, "essai.wav", hote["station"])
    debut, fin = P.COTE_S * 1000, (P.COTE_S + secondes) * 1000
    poids = [(min(b, fin) - max(a, debut), c, d) for a, b, c, d in details if min(b, fin) > max(a, debut)]
    total = sum(w for w, _, _ in poids)
    res = {"lot": lot, "numero": numero, "source": source, "hote": hote["class"], "secondes": secondes,
           "meme_station": bool(autre) and autre["station"] == hote["station"],
           "doute_autre": round(sum(w * d["autre"] for w, _, d in poids) / total, 3) if total else None,
           "part_autre_ina": round(sum(w * d["ina"] for w, _, d in poids) / total, 3) if total else None,
           "variantes": {}}
    for nom_v, _, _, residuel in VARIANTES:
        rows = par_variante[nom_v]
        blocs, evenements = blocs_de(rows, residuel)
        vus = list(evenements) + [b for b in blocs if b.label is ClassLabel.AUTRE]
        res["variantes"][nom_v] = [  # ordre : voir `champs_variante` (compact : sortie plafonnée)
            int(P.couverture(rows, debut, fin, "autre") > 0 and P.couverture(vus, debut, fin, "autre") >= 0.5),
            int(P.couverture(rows, debut, fin, "musique") > 0.5),
            int(P.couverture([b for b in blocs if b.label.value in P.RESIDUS], debut, fin, "autre") >= 0.5),
            max(("parole", "musique", "pub", "jingle", "silence", "autre"),
                key=lambda c: P.couverture(rows, debut, fin, c))]
    return res


def fichier(job):
    nom, station, annotes = job
    _, par_variante = analyser(CORPUS / nom, nom, station)
    out = {}
    for nom_v, _, _, residuel in VARIANTES:
        rows = par_variante[nom_v]
        blocs, evenements = blocs_de(rows, residuel)
        c = Counter()
        c["ms_perdues"] += abs(sum(p.end_ms - p.start_ms for p in rows) - sum(b.end_ms - b.start_ms for b in blocs))
        c["voisins_de_meme_classe"] += sum(a.label is b.label for a, b in zip(blocs, blocs[1:]))
        c["pub_ou_jingle_absorbes"] += sum(e.label.value in ("pub", "jingle") for e in evenements)
        for a, b in P.suites_residuelles(rows):
            if b - a < residuel:
                c["residus_courts_qui_coupent_un_bloc"] += any(a < x.end_ms < b for x in blocs[:-1])
        for s in annotes:
            a, b, k = s["start_ms"], s["end_ms"], s["class"]
            d = b - a
            if d <= 0:
                continue
            c[f"{k}, ms annotees"] += d
            c[f"{k}, ms justes"] += round(P.couverture(rows, a, b, k) * d)
            c[f"{k}, ms devenues autre"] += round(P.couverture(rows, a, b, "autre") * d)
        out[nom_v] = c
    return out


def main():
    garde()
    S = [s for s in segments() if (CORPUS / s["file"]).is_file()]
    stations = sorted({s["station"] for s in S})
    autres = sorted((s for s in S if s["class"] == "autre" and s["end_ms"] - s["start_ms"] >= 1000), key=lambda s: (s["start_ms"] - s["end_ms"], s["id"]))
    niveaux = {s["id"]: P.niveau_db(s) for s in autres}
    autres = [s for s in autres if niveaux[s["id"]] >= segmenter.AUDIBLE_DB]
    jobs = []
    for k, st in enumerate(stations):  # lot "preuve" : les injections de la preuve, à l'identique
        for classe in P.PRINCIPALES:
            hote = P.choisir(S, classe, st)
            if hote is None:
                continue
            for d in P.DUREES:
                jobs.append(("preuve", None, hote, None, "bruit_blanc", d))
                if autres:
                    a = autres[k % len(autres)]
                    jobs.append(("preuve", k % len(autres), hote, a, "autre_reel", d))
    for n, a in enumerate(autres):  # lot "meme_station" : chaque extrait réel chez sa propre station
        for classe in P.PRINCIPALES:
            hote = P.choisir(S, classe, a["station"])
            if hote is not None:
                jobs += [("meme_station", n, hote, a, "autre_reel", d) for d in (10, 30)]
    out = {"essais": len(jobs), "variantes": [v[0] for v in VARIANTES],
           "champs_variante": ["vu_autre", "dit_musique", "segment", "classe"],
           "garde_actuelle": {k: v for k, v in json.loads((ROOT / "api/src/antenly_api/segmentation/models/fr04-classifier.json").read_text())["autre_guard"].items()},
           "extraits": [{"numero": n, "ms_annotees": a["end_ms"] - a["start_ms"], "dbfs": round(niveaux[a["id"]], 1)} for n, a in enumerate(autres)]}
    RES.mkdir(parents=True, exist_ok=True)
    save = lambda: (RES / "isc8.json").write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")))
    ctx = mp.get_context("spawn")
    essais = []
    with ProcessPoolExecutor(P.COEURS, mp_context=ctx) as pool:
        for i, r in enumerate(pool.map(injection, jobs)):
            essais.append(r)
            P.etape(f"essais {i + 1} sur {len(jobs)}")
    out["detail"] = essais
    save()
    par = {}
    for s in S:
        par.setdefault(s["file"], []).append(s)
    total, pannes = {v[0]: Counter() for v in VARIANTES}, Counter()
    with ProcessPoolExecutor(P.COEURS, mp_context=ctx) as pool:
        fu = [pool.submit(fichier, (f, q[0]["station"], q)) for f, q in sorted(par.items())]
        for i, f in enumerate(fu):
            try:
                for nom_v, c in f.result().items():
                    total[nom_v].update(c)
            except Exception as e:
                pannes[type(e).__name__] += 1
            P.etape(f"fichiers {i + 1} sur {len(fu)} pannes {sum(pannes.values())}")
    out["fichiers"] = {v: dict(c) for v, c in total.items()}
    out["pannes"] = dict(pannes)
    out["termine"] = True
    save()


if __name__ == "__main__":
    main()
