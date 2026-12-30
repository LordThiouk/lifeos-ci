"""Avant / après le correctif des deux défauts, mêmes fichiers, même machine.
Frontières et classes identiques partout sauf sur les silences audibles. Ne sortent que des comptes."""
import json, os, subprocess, sys
from collections import Counter
from itertools import pairwise
from pathlib import Path

ROOT, AVANT = Path(os.environ["CIBLE"]), Path(os.environ["AVANT"])
CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
TMP = Path(os.environ["BANC_TMP"])
ECOUTE = ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")
lot, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])

if lot == "train":
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
    from commun import garde, segments
    garde()
    tous = segments()
else:  # les six heures d'écoute : sorties des machines seulement, aucune réponse lue
    tous = [{"id": s, "file": f"sondage-2026-12-27/{s}.opus", "station": s,
             "start_ms": 120_000, "end_ms": 3_720_000} for s in ECOUTE]
noms = sorted({s["file"] for s in tous})[part::parts]
manifest = TMP / "manifest.json"
manifest.write_text(json.dumps({"segments": [s for s in tous if s["file"] in set(noms)]}))


def lancer(racine, args, out):
    r = subprocess.run([str(racine / "api/.venv/bin/python"), "-W", "ignore", *args],
                       cwd=racine / "api", capture_output=True, text=True)
    if not out.is_file():
        sys.exit(f"RuntimeError: passe {out.stem} code {r.returncode}")
    Path("/tmp/etape").write_text(f"{out.stem} fait")
    return json.loads(out.read_text())


def passe(racine, nom):
    out = TMP / f"{nom}.json"
    return lancer(racine, ["-m", "antenly_api.segmentation.segmenter", "--manifest", str(manifest),
                           "--audio-root", str(CORPUS), "--archive", "/nul/a.csv",
                           "--cache", str(TMP / f"cache-{nom}"), "--jobs", "4", "--out", str(out)], out)


DIRECT = """
import json, sys
from antenly_api.segmentation import segmenter
out = {}
for s in %r:
    f = f"sondage-2026-12-27/{s}.opus"
    a = segmenter.analyse_file(sys.argv[1] + "/" + f, station=s, file_name=f, archive_path="/nul/a.csv")
    out[s] = [[x.start_ms, x.end_ms, x.label.value, x.overlap_music_speech] for x in a.spans]
open(sys.argv[2], "w").write(json.dumps(out))
""" % (ECOUTE,)


def coherence(nom):
    r = subprocess.run([str(ROOT / "api/.venv/bin/python"), "-m", "antenly_api.eval.coherence",
                        "--predictions", str(TMP / f"{nom}.json")], cwd=ROOT / "api",
                       capture_output=True, text=True)
    return {"code": r.returncode, **json.loads(r.stdout)}


def label(rows, at):
    return next((r[2] for r in rows if r[0] <= at < r[1]), None)


def diffs(x, y):
    cuts = sorted({t for rows in (x, y) for r in rows for t in r[:2]})
    return [(a, b, label(x, a), label(y, a)) for a, b in pairwise(cuts) if label(x, a) != label(y, a)]


def changements(rows):
    return {b[0] for a, b in pairwise(rows) if a[2] != b[2]}


a, b = passe(AVANT, "avant"), passe(ROOT, "apres")


def reunir(xs):
    out = []
    for s, e in sorted(xs):
        if out and s <= out[-1][1]:
            out[-1][1] = max(out[-1][1], e)
        else:
            out.append([s, e])
    return out


def commun_ms(s, e, xs):
    return sum(max(0, min(e, q) - max(s, p)) for p, q in xs)


c, dehors_par_classe, cas = Counter(fichiers=len(noms)), Counter(), []
for f in sorted(set(a["blocks"]) | set(b["blocks"])):
    av, ap = a["timeline"].get(f, []), b["timeline"].get(f, [])
    conv = reunir((s, e) for s, e, was, now in diffs(av, ap) if (was, now) == ("silence", "autre"))
    bd = diffs(a["blocks"].get(f, []), b["blocks"].get(f, []))
    for s, e in reunir((s, e) for s, e, *_ in bd):
        dedans = commun_ms(s, e, conv)
        c["ecarts_de_bloc"] += 1
        c["ecarts_de_bloc_ms"] += e - s
        c["dans_les_silences_ms"] += dedans
        c["hors_silences_ms"] += e - s - dedans
        c["ecarts_touchant_un_silence_converti"] += any(p <= e and q >= s for p, q in conv)
        labels = Counter()
        for t in ap:
            d = max(0, min(e, t[1]) - max(s, t[0])) - commun_ms(max(s, t[0]), max(s, t[0], min(e, t[1])), conv)
            if d > 0:
                labels[t[2]] += d
        dehors_par_classe.update(labels)
        blocs = lambda rows: [[r[2], r[1] - r[0]] for r in rows if r[0] < e and r[1] > s]
        cas.append({"ecart_ms": e - s, "silence_converti_dedans_ms": dedans,
                    "passages_hors_silence_ms": dict(labels),
                    "blocs_avant": blocs(a["blocks"].get(f, [])), "blocs_apres": blocs(b["blocks"].get(f, []))})
RES.mkdir(parents=True, exist_ok=True)
(RES / f"blocdiag-{lot}-{part}.json").write_text(json.dumps(
    {"part": part, "comptes": dict(c), "hors_silences_par_classe_de_passage_ms": dict(dehors_par_classe),
     "cas": cas[:200]}, ensure_ascii=False, separators=(",", ":")))
