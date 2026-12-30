"""Avant / après le retrait de l'option A, mêmes fichiers, même machine.
Tout doit être identique, sauf les événements « répétition reconnue » retirés. Ne sortent que des comptes."""
import json, os, subprocess, sys
from collections import Counter
from pathlib import Path

ROOT, AVANT = Path(os.environ["CIBLE"]), Path(os.environ["AVANT"])
CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
TMP = Path(os.environ["BANC_TMP"])
ECOUTE = ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")
lot, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
archive = lot == "archive"

if lot in ("train", "archive"):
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
stations = {s["file"]: s.get("station") for s in tous}
source = [] if archive else ["--archive", "/nul/a.csv"]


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
                           "--audio-root", str(CORPUS), *source,
                           "--cache", str(TMP / f"cache-{nom}"), "--jobs", "4", "--out", str(out)], out)


DIRECT = """
import json, sys
from antenly_api.segmentation import segmenter
out = {}
for f, station in json.loads(open(sys.argv[2]).read()):
    kw = {} if sys.argv[4] == "archive" else {"archive_path": "/nul/a.csv"}
    a = segmenter.analyse_file(sys.argv[1] + "/" + f, station=station, file_name=f, **kw)
    out[f] = {"spans": [[x.start_ms, x.end_ms, x.label.value, x.overlap_music_speech] for x in a.spans],
              "reconnus": [list(r) for r in a.recognized_events()] if hasattr(a, "recognized_events") else []}
open(sys.argv[3], "w").write(json.dumps(out))
"""


def direct(racine, nom, fichiers):
    liste = TMP / f"{nom}-liste.json"
    liste.write_text(json.dumps([[f, stations[f]] for f in fichiers]))
    out = TMP / f"{nom}.json"
    return lancer(racine, ["-c", DIRECT, str(CORPUS), str(liste), str(out), lot], out)


def coherence(nom):
    r = subprocess.run([str(ROOT / "api/.venv/bin/python"), "-m", "antenly_api.eval.coherence",
                        "--predictions", str(TMP / f"{nom}.json")], cwd=ROOT / "api",
                       capture_output=True, text=True)
    return {"code": r.returncode, **json.loads(r.stdout)}


def presents(rows, start, end, label):
    return 2 * sum(max(0, min(x[1], end) - max(x[0], start)) for x in rows if x[2] == label) >= end - start


a, b = passe(AVANT, "avant"), passe(ROOT, "apres")
c = Counter(fichiers=len(noms), fichiers_avant=a["files_processed"], fichiers_apres=b["files_processed"])
retires = Counter()
ids = lambda d: {(p["file"], p["id"]): (p["predicted_class"], p["overlap_music_speech"]) for p in d["predictions"]}
x, y = ids(a), ids(b)
c["lignes"] = len(y)
c["lignes_differentes"] = sum(x.get(k) != y.get(k) for k in set(x) | set(y))
for cle in ("timeline", "blocks", "boundaries", "spans", "absorbed"):
    c[f"{cle}_fichiers_differents"] = sum(a[cle].get(f) != b[cle].get(f) for f in set(a[cle]) | set(b[cle]))
c["frontieres"] = sum(map(len, b["boundaries"].values()))
for f in set(a["events"]) | set(b["events"]):
    av = Counter(tuple(r) for r in a["events"].get(f, []))
    ap = Counter(tuple(r) for r in b["events"].get(f, []))
    c["evenements_avant"] += sum(av.values())
    c["evenements_apres"] += sum(ap.values())
    c["evenements_ajoutes"] += sum((ap - av).values())
    for row, n in (av - ap).items():
        reconnu = len(row) == 4 and row[3] == "repetition_reconnue"
        c["evenements_retires"] += n
        c["evenements_retires_autres"] += 0 if reconnu else n
        court = "moins_de_1s" if row[1] - row[0] < 1000 else "1s_et_plus"
        retires[f"{row[2]} {court}"] += n
c["evenements_reconnus_restants"] = sum(len(r) == 4 for rows in b["events"].values() for r in rows)
c["sortie_repeats_restante"] = int("repeats" in b)
res = {"lot": lot, "part": part, "comptes": dict(c), "retires": dict(retires),
       "coherence_apres": coherence("apres")}

fichiers = sorted(b["timeline"])
one, two = direct(AVANT, "da", fichiers[::4]), direct(ROOT, "db", fichiers[::4])
res["analyse_file"] = {
    "fichiers": len(fichiers[::4]),
    "segments": sum(len(v["spans"]) for v in two.values()),
    "fichiers_segments_differents": sum(one[f]["spans"] != two[f]["spans"] for f in one),
}
liste = TMP / "liste.json"
liste.write_text(json.dumps([[f, stations[f]] for f in fichiers]))
out = TMP / "lissage.json"
res["lissage"] = lancer(ROOT, [str(Path(__file__).with_name("lissage.py")), str(CORPUS), str(liste), str(out), lot], out)
RES.mkdir(parents=True, exist_ok=True)
(RES / f"retrait-{lot}-{part}.json").write_text(json.dumps(res, ensure_ascii=False, separators=(",", ":")))
