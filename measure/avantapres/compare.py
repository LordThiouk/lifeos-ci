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
c = Counter(fichiers=len(noms), fichiers_avant=a["files_processed"], fichiers_apres=b["files_processed"])
paires = Counter()
ids = lambda d: {(p["file"], p["id"]): (p["predicted_class"], p["overlap_music_speech"]) for p in d["predictions"]}
x, y = ids(a), ids(b)
c["lignes"] = len(y)
c["lignes_differentes"] = sum(x.get(k) != y.get(k) for k in set(x) | set(y))
for f in sorted(set(a["timeline"]) | set(b["timeline"])):
    av, ap = a["timeline"].get(f, []), b["timeline"].get(f, [])
    d = diffs(av, ap)
    for s, e, was, now in d:
        paires[f"{was} -> {now}"] += e - s
    conv = [(s, e) for s, e, was, now in d if (was, now) == ("silence", "autre")]
    silences = [r for r in av if r[2] == "silence" and any(s < r[1] and e > r[0] for s, e in conv)]
    c["silences_convertis"] += len(silences)
    c["silences_convertis_ms"] += sum(e - s for s, e in conv)
    c["ecarts_de_classe_hors_silence_vers_autre"] += sum((w, n) != ("silence", "autre") for *_, w, n in d)
    bords = {t for r in silences for t in r[:2]}
    fa, fb = set(a["boundaries"].get(f, [])), set(b["boundaries"].get(f, []))
    c["frontieres_avant"] += len(fa)
    c["frontieres_apres"] += len(fb)
    c["frontieres_retirees"] += len(fa - fb)
    c["frontieres_ajoutees"] += len(fb - fa)
    c["frontieres_differentes_hors_bords"] += len((fa ^ fb) - bords)
    coupes = lambda rows: {t for r in rows for t in r[:2]}
    c["coupes_differentes_hors_bords"] += len((coupes(av) ^ coupes(ap)) - bords)
    for s, e, was, now in diffs(a["blocks"].get(f, []), b["blocks"].get(f, [])):
        dans = any(s >= p and e <= q for p, q in conv)
        paires[f"bloc {was} -> {now}"] += e - s
        c["blocs_ms_differents"] += e - s
        c["blocs_ms_differents_hors_silences_convertis"] += 0 if dans else e - s
    lis = lambda d, bloc: {tuple(r) for r in d["absorbed"].get(f, []) if (r[3] == "bloc") is bloc}
    va, vb = lis(a, False), lis(b, False)
    c["absorbed_avant"] += len(va)
    c["absorbed_apres"] += len(vb)
    c["absorbed_retirees"] += len(va - vb)
    c["absorbed_retirees_ms"] += sum(r[1] - r[0] for r in va - vb)
    c["absorbed_ajoutees"] += len(vb - va)
    deja = {r[:3] for r in va} | {r[:3] for r in lis(a, True)}
    neufs = [r for r in vb - va if r[:3] not in deja]
    c["absorbed_passages_neufs"] += len(neufs)
    c["absorbed_passages_neufs_ms"] += sum(r[1] - r[0] for r in neufs)
    c["blocs_evenements_avant"] += len(lis(a, True))
    c["blocs_evenements_apres"] += len(lis(b, True))
res = {"lot": lot, "part": part, "comptes": dict(c), "classes_ms": dict(paires),
       "coherence_avant": coherence("avant"), "coherence_apres": coherence("apres")}
if lot != "train":  # ce que le tirage d'écoute relirait : analyse_file, segment par segment
    one = lancer(AVANT, ["-c", DIRECT, str(CORPUS), str(TMP / "da.json")], TMP / "da.json")
    two = lancer(ROOT, ["-c", DIRECT, str(CORPUS), str(TMP / "db.json")], TMP / "db.json")
    res["analyse_file_segments"] = sum(map(len, two.values()))
    res["analyse_file_fichiers_differents"] = sum(one[s] != two[s] for s in one)
RES.mkdir(parents=True, exist_ok=True)
(RES / f"avantapres-{lot}-{part}.json").write_text(json.dumps(res, ensure_ascii=False, separators=(",", ":")))
