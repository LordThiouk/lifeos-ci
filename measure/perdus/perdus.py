"""Combien de passages réels le chemin « répétition refusée » fait disparaître d'`absorbed`,
et combien de silences audibles `predict_manifest` laisse en silence (`analyse_file` les dit autre).
Modèle livré, aucune réponse lue, rien de modifié. Ne sortent que des comptes."""
import json, os, sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
import multiprocessing as mp
from pathlib import Path

sys.path.insert(0, str(Path(os.environ["CIBLE"]) / "api/src"))
from antenly_api.segmentation import classifier, segmenter
from antenly_api.segmentation.blocks import Piece, build_blocks

CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
TMP = Path(os.environ["BANC_TMP"])


def union_ms(rows):
    total, end = 0, -1
    for a, b in sorted((r[0], r[1]) for r in rows):
        total += max(0, b - max(a, end))
        end = max(end, b)
    return total


def fichier(job):
    nom, station = job
    model = segmenter.shipped_model()
    raw = segmenter.analyse_file(CORPUS / nom, TMP / "fp", with_yamnet=True, classify=False,
                                 file_name=nom, archive_path="/nul/a.csv")
    apres = classifier._drop_refused_repeats(raw, model, station)
    spans = classifier.classify_spans(raw, model, station=station)
    _, events = build_blocks(Piece(s.start_ms, s.end_ms, s.label) for s in spans)
    emis = set(raw.absorbed)
    lisibles = {r[:3] for r in emis} | {(e.start_ms, e.end_ms, e.label.value) for e in events}
    perdus = [r for r in apres.absorbed if r[:3] not in lisibles]
    faux = sorted(emis - set(apres.absorbed))
    audibles = segmenter.keep_audible_as_autre(spans, raw.rms)
    muets = [(s.start_ms, s.end_ms) for s in spans if s.label.value == "silence"]
    restes = [(s.start_ms, s.end_ms) for s in audibles if s.label.value == "silence"]
    ms = sum(b - a for a, b in muets) - sum(b - a for a, b in restes)
    c = Counter(fichiers=1, duree_ms=raw.duration_ms,
                fichiers_avec_refus=int(apres is not raw),
                perdus=len(perdus), perdus_ms=union_ms(perdus),
                fichiers_avec_perdus=int(bool(perdus)),
                entrees_devenues_fausses=len(faux), fausses_ms=union_ms(faux),
                silences_audibles=len(set(muets) - set(restes)), silences_audibles_ms=ms,
                fichiers_avec_silences_audibles=int(ms > 0))
    for r in perdus:
        c[f"perdus_classe_{r[2]}"] += 1
        c[f"perdus_ms_classe_{r[2]}"] += r[1] - r[0]
        c[f"perdus_raison_{r[3]}"] += 1
    return c


def main():
    lot, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    if lot == "train":
        sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
        from commun import garde, segments
        garde()
        tous = {s["file"]: s["station"] for s in segments()}
    else:  # les six heures d'écoute : sorties du modèle seulement
        tous = {f"sondage-2026-12-27/{s}.opus": s
                for s in ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")}
    jobs = [(f, tous[f]) for f in sorted(tous)[part::parts] if (CORPUS / f).is_file()]
    total, pannes = Counter(), Counter()
    with ProcessPoolExecutor(4, mp_context=mp.get_context("spawn")) as pool:
        for i, f in enumerate([pool.submit(fichier, j) for j in jobs]):
            try:
                total.update(f.result())
            except Exception as e:
                pannes[type(e).__name__] += 1
            Path("/tmp/etape").write_text(f"fichiers {i + 1} sur {len(jobs)} pannes {sum(pannes.values())}")
    RES.mkdir(parents=True, exist_ok=True)
    (RES / f"perdus-{lot}-{part}.json").write_text(json.dumps(
        {"lot": lot, "part": part, "attendus": len(jobs), "pannes": dict(pannes), "comptes": dict(total)},
        separators=(",", ":")))


if __name__ == "__main__":
    main()
