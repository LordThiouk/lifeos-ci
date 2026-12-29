"""A1 / A3 : effet de chaque durée du segmenteur, sur l'entraînement seul, modèle livré.

Règle de lecture fixée avant le run (Papa, 2026-12-29) : trois notes par réglage,
(1) exactitude en durée Parole + Musique des blocs sur les extraits annotés,
(2) la même sur les quatre classes, (3) F1 des changements de classe à 2 s.
La valeur actuelle est gardée si aucun autre réglage ne la dépasse d'au moins 1 point
sur une de ces notes. Sinon : rien ne change et les chiffres sont montrés à Papa."""
import json, os, sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
import multiprocessing as mp
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
from commun import CORPUS, PRD, RES, ROOT, garde, segments
sys.path.insert(0, str(ROOT / "api/src"))
from antenly_api.eval.boundaries import boundary_f1_from_manifest
from antenly_api.segmentation import segmenter, yamnet
from antenly_api.segmentation.blocks import Piece, build_blocks
from antenly_api.segmentation.boundary_smoothing import SmoothingParams

TMP = Path(os.environ["BANC_TMP"])


def v(window=1000, run=1000, floor=1000, jingle=20.0, pub=90.0, jocc=30.0, pocc=120.0):
    return dict(window=window, run=run, floor=floor, jingle=jingle, pub=pub, jocc=jocc, pocc=pocc)


VARIANTES = {
    "actuel": v(),
    "fenetre_500": v(window=500), "fenetre_2000": v(window=2000),
    "run_et_fusion_500": v(run=500), "run_et_fusion_2000": v(run=2000),
    "lissage_entier_500": v(window=500, run=500), "lissage_entier_2000": v(window=2000, run=2000),
    "plancher_500": v(floor=500), "plancher_2000": v(floor=2000),
    "tout_500": v(window=500, run=500, floor=500), "tout_2000": v(window=2000, run=2000, floor=2000),
    "jingle_10": v(jingle=10.0), "jingle_30": v(jingle=30.0),
    "pub_45": v(pub=45.0), "pub_135": v(pub=135.0),
    "occurrence_jingle_15": v(jocc=15.0), "occurrence_jingle_45": v(jocc=45.0),
    "occurrence_pub_60": v(pocc=60.0), "occurrence_pub_180": v(pocc=180.0),
}


def memo(fonction, cache):
    def f(*a, **k):
        cle = (fonction, k.get("start_s"), k.get("dur_s"))
        if cle not in cache:
            cache[cle] = fonction(*a, **k)
        return cache[cle]
    return f


def fichier(job):
    nom, annotes = job
    cache = {}  # un fichier : décodage, ina et YAMNet calculés une fois
    originaux = segmenter.decode_16k, segmenter.ina_timeline, yamnet.analyse
    segmenter.decode_16k, segmenter.ina_timeline, yamnet.analyse = (memo(f, cache) for f in originaux)
    modele = segmenter.shipped_model()
    out = {}
    try:
        for nom_variante, p in VARIANTES.items():
            segmenter.MIN_SEGMENT_MS = p["floor"]
            segmenter.JINGLE_MAX_S, segmenter.PUB_MAX_S = p["jingle"], p["pub"]
            segmenter.JINGLE_OCCURRENCE_MAX_S, segmenter.PUB_OCCURRENCE_MAX_S = p["jocc"], p["pocc"]
            a = segmenter.analyse_file(
                CORPUS / nom, TMP / "fp", model=modele, station=annotes[0]["station"], file_name=nom,
                archive_path="/nul/a.csv",
                smoothing_params=SmoothingParams(p["window"], p["run"], p["run"]))
            blocs, _ = build_blocks(Piece(s.start_ms, s.end_ms, s.label) for s in a.spans)
            c = Counter()
            for s in annotes:
                if s["class"] not in PRD:
                    continue
                d = s["end_ms"] - s["start_ms"]
                juste = sum(max(0, min(b.end_ms, s["end_ms"]) - max(b.start_ms, s["start_ms"]))
                            for b in blocs if b.label.value == s["class"])
                c[f"total_{s['class']}"] += d
                c[f"juste_{s['class']}"] += juste
            f1 = boundary_f1_from_manifest(
                [{**s, "status": "reviewed"} for s in annotes], {nom: segmenter.class_change_boundaries(a.spans)}, tolerance_ms=2000)
            for k in ("matched", "predicted", "annotated"):
                c[k] += int(f1[k])
            out[nom_variante] = c
    finally:
        segmenter.decode_16k, segmenter.ina_timeline, yamnet.analyse = originaux
    return out


def main():
    part, parts = int(sys.argv[1]), int(sys.argv[2])
    garde()
    par = {}
    for s in segments():
        par.setdefault(s["file"], []).append(s)
    jobs = [(f, par[f]) for f in sorted(par)[part::parts] if (CORPUS / f).is_file()]
    total = {n: Counter() for n in VARIANTES}
    pannes = Counter()
    with ProcessPoolExecutor(4, mp_context=mp.get_context("spawn")) as pool:
        for i, f in enumerate([pool.submit(fichier, j) for j in jobs]):
            try:
                for n, c in f.result().items():
                    total[n].update(c)
            except Exception as e:
                pannes[type(e).__name__] += 1
            Path("/tmp/etape").write_text(f"fichiers {i + 1} sur {len(jobs)} pannes {sum(pannes.values())}")
    RES.mkdir(parents=True, exist_ok=True)
    (RES / f"sensibilite-{part}.json").write_text(json.dumps(
        {"part": part, "fichiers": len(jobs), "pannes": dict(pannes),
         "comptes": {n: dict(c) for n, c in total.items()}}, separators=(",", ":")))


if __name__ == "__main__":
    main()
