"""Le lissage peut-il faire disparaître une pub ou un jingle d'au moins 1 s ? Comptes seulement.
(1) accepté par le modèle au premier passage d'A4, absent de la sortie finale ;
(2) présent avant lissage (ina ou répétition), absent après lissage, puis soumis au modèle."""
import json, sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from multiprocessing import get_context

from antenly_api.annotation.models import ClassLabel
from antenly_api.segmentation import classifier, segmenter

PUBS = (ClassLabel.PUB, ClassLabel.JINGLE)


def couvert(spans, debut, fin):
    """Au moins la moitié de [debut, fin) est sous un segment pub ou jingle."""
    ms = sum(max(0, min(s.end_ms, fin) - max(s.start_ms, debut)) for s in spans if s.label in PUBS)
    return 2 * ms >= fin - debut


def un(job):
    corpus, fichier, station, lot = job
    model = segmenter.shipped_model()
    kw = {} if lot == "archive" else {"archive_path": "/nul/a.csv"}
    brut = segmenter.analyse_file(corpus + "/" + fichier, station=station, file_name=fichier,
                                  classify=False, with_yamnet=True, **kw)
    c = Counter(fichiers=1)
    fenetres = [(s.start_ms, s.end_ms) for s in brut.spans
                if brut.ina_layer and s.label in PUBS and brut.is_repeated(s.start_ms, s.end_ms)]
    verdicts = classifier.classify_windows(brut, model, fenetres, station=station)
    acceptes = [w for w, v in zip(fenetres, verdicts) if ClassLabel(v["predicted_class"]) in PUBS]
    relu = classifier._drop_refused_repeats(brut, model, station)
    final = segmenter.relabel(brut, model, station=station).spans
    c["p1_repetitions_lues"] += len(fenetres)
    c["p1_acceptees"] += len(acceptes)
    c["p1_fichiers_relisses"] += relu is not brut
    for debut, fin in acceptes:
        if not couvert(final, debut, fin):
            c["p1_acceptees_absentes_a_la_sortie"] += 1
            c["p1_dont_lissage" if not couvert(relu.spans, debut, fin) else "p1_dont_relecture_du_modele"] += 1
    absorbes = []
    for analyse in ([brut] if relu is brut else [brut, relu]):
        avant = segmenter._merge_same_label(segmenter.spans_from_timeline(
            analyse.timeline, analyse.speech, analyse.music, analyse.low_ratio, analyse.duration_ms))
        longs = [(s.start_ms, s.end_ms) for s in avant if s.label in PUBS and s.end_ms - s.start_ms >= 1000]
        c["p2_avant_lissage_1s_et_plus"] += len(longs)
        absorbes += [(analyse, w) for w in longs if not couvert(analyse.spans, *w)]
    c["p2_disparus_au_lissage"] += len(absorbes)
    for analyse, fenetre in absorbes:
        v = classifier.classify_windows(analyse, model, [fenetre], station=station)[0]
        c["p2_disparus_que_le_modele_dirait_pub_ou_jingle"] += ClassLabel(v["predicted_class"]) in PUBS
    return c


if __name__ == "__main__":
    corpus, liste, sortie, lot = sys.argv[1:5]
    jobs = [(corpus, f, s, lot) for f, s in json.loads(open(liste).read())]
    total = Counter()
    with ProcessPoolExecutor(4, mp_context=get_context("spawn")) as pool:
        for c in pool.map(un, jobs):
            total += c
    open(sortie, "w").write(json.dumps(total))
