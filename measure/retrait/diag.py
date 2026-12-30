"""Le cas accepté au premier passage et absent à la sortie : ses bornes ont-elles bougé ? Nombres et classes seuls."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
from multiprocessing import get_context
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from lissage import PUBS, couvert
from antenly_api.annotation.models import ClassLabel
from antenly_api.segmentation import classifier, segmenter


def un(job):
    corpus, fichier, station = job
    model = segmenter.shipped_model()
    brut = segmenter.analyse_file(corpus + "/" + fichier, station=station, file_name=fichier,
                                  classify=False, with_yamnet=True, archive_path="/nul/a.csv")
    fenetres = [(s.start_ms, s.end_ms) for s in brut.spans
                if brut.ina_layer and s.label in PUBS and brut.is_repeated(s.start_ms, s.end_ms)]
    verdicts = classifier.classify_windows(brut, model, fenetres, station=station)
    relu = classifier._drop_refused_repeats(brut, model, station)
    final = segmenter.relabel(brut, model, station=station).spans
    cas = []
    for (a, b), v in zip(fenetres, verdicts):
        if ClassLabel(v["predicted_class"]) not in PUBS or couvert(final, a, b):
            continue
        def autour(spans):
            return [[s.start_ms - a, s.end_ms - a, s.label.value] for s in spans if s.start_ms < b and s.end_ms > a]
        lus = [(s.start_ms, s.end_ms) for s in relu.spans if s.start_ms < b and s.end_ms > a]
        cas.append({
            "debut_ms": a, "fin_ms": b, "fenetre_ms": b - a, "premiere_lecture": v["predicted_class"],
            "avant_relissage": autour(brut.spans), "apres_relissage": autour(relu.spans),
            "sortie": autour(final),
            "bornes_inchangees": (a, b) in lus,
            "repetee_apres": [relu.is_repeated(*w) for w in lus],
            "lecture_apres": [x["predicted_class"] for x in
                              classifier.classify_windows(relu, model, lus, station=station)],
        })
    return cas


if __name__ == "__main__":
    lot, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    corpus, res = os.environ["CORPUS_DIR"], Path(os.environ["RESULT_DIR"])
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
    from commun import garde, segments
    garde()
    stations = {s["file"]: s.get("station") for s in segments()}
    noms = sorted(stations)[part::parts]
    out = []
    with ProcessPoolExecutor(4, mp_context=get_context("spawn")) as pool:
        prive = []
        for f, c in zip(noms, pool.map(un, [(corpus, f, stations[f]) for f in noms])):
            out += c
            stem = f.split("/")[-1].rsplit(".", 1)[0]
            prive += [(stem, f"{x.pop('debut_ms')}-{x.pop('fin_ms')}") for x in c]
    if os.environ.get("PRIVE_DIR"):
        Path(os.environ["PRIVE_DIR"], "liste.json").write_text(json.dumps(
            {"fichiers": [p[0] for p in prive], "temps_ms": [p[1] for p in prive]}))
    res.mkdir(parents=True, exist_ok=True)
    (res / f"diag-{part}.json").write_text(json.dumps({"fichiers": len(noms), "cas": out}))
