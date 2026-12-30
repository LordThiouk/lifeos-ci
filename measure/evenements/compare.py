"""Avant / après les événements des pubs et jingles reconnus, mêmes fichiers, même machine.
Tout doit être identique, sauf des événements ajoutés. Ne sortent que des comptes."""
import json, os, subprocess, sys
from collections import Counter
from pathlib import Path

ROOT, AVANT = Path(os.environ["CIBLE"]), Path(os.environ["AVANT"])
CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
TMP = Path(os.environ["BANC_TMP"])
ECOUTE = ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")
# Les deux cas réels du Max F0 : lignes de l'archive (entraînement).
CAS = (3547, 12873)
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
ajoutes = Counter()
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
    c["evenements_retires"] += sum((av - ap).values())
    for row, n in (ap - av).items():
        reconnu = len(row) == 4 and row[3] == "repetition_reconnue"
        c["evenements_ajoutes"] += n
        c["evenements_ajoutes_non_reconnus"] += 0 if reconnu else n
        court = "moins_de_1s" if row[1] - row[0] < 1000 else "1s_et_plus"
        ajoutes[f"{row[2]} {court}"] += n
for f, rows in b["repeats"].items():
    for s, e, label in rows:
        court = "moins_de_1s" if e - s < 1000 else "1s_et_plus"
        c[f"reconnus_{label}_{court}"] += 1
res = {"lot": lot, "part": part, "comptes": dict(c), "ajoutes": dict(ajoutes),
       "coherence_apres": coherence("apres")}

if not archive:  # analyse_file : mêmes segments avant et après, mêmes événements que predict_manifest
    fichiers = sorted(b["timeline"])
    if lot == "train":
        fichiers = fichiers[::4]  # un fichier sur quatre
    one, two = direct(AVANT, "da", fichiers), direct(ROOT, "db", fichiers)
    res["analyse_file"] = {
        "fichiers": len(fichiers),
        "segments": sum(len(v["spans"]) for v in two.values()),
        "fichiers_segments_differents": sum(one[f]["spans"] != two[f]["spans"] for f in fichiers),
        "fichiers_evenements_differents_de_predict": sum(
            sorted(map(tuple, two[f]["reconnus"]))
            != sorted(tuple(r) for r in b["events"].get(f, []) if len(r) == 4)
            for f in fichiers),
    }
else:
    lignes = (ROOT / "data/corpus/preannotation/full-v1/segments.csv").read_text().splitlines()
    vus = []
    for numero in CAS:
        col = lignes[numero - 1].split(",")
        station, debut, fin, label = col[0], round(float(col[4]) * 1000), round(float(col[5]) * 1000), col[8]
        for f in [f for f in noms if f.split("/")[-1].rsplit(".", 1)[0] == col[2].split("/")[-1].rsplit(".", 1)[0]]:
            seul = direct(ROOT, f"cas{numero}", [f])[f]
            court = [debut, fin, label]
            vus.append({
                "ligne": numero, "station": station, "debut_ms": debut, "fin_ms": fin, "classe": label,
                "reconnu": court in b["repeats"].get(f, []),
                "en_segment": presents(b["timeline"][f], debut, fin, label),
                "en_evenement_avant": presents(a["events"].get(f, []), debut, fin, label),
                "en_evenement_apres": presents(b["events"].get(f, []), debut, fin, label),
                "en_evenement_analyse_file": presents(seul["reconnus"], debut, fin, label),
            })
    res["cas_reels"] = vus
RES.mkdir(parents=True, exist_ok=True)
(RES / f"evenements-{lot}-{part}.json").write_text(json.dumps(res, ensure_ascii=False, separators=(",", ":")))
