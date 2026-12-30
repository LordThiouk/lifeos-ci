"""Liste des événements « répétition reconnue » sur l'entraînement, pour le diagnostic.
La liste (identifiants) ne part que vers le dépôt privé ; l'artefact public n'a que des comptes."""
import json, os, subprocess, sys
from collections import Counter
from pathlib import Path

ROOT = Path(os.environ["CIBLE"])
CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
TMP, PRIVE = Path(os.environ["BANC_TMP"]), Path(os.environ["PRIVE_DIR"])
lot, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
from commun import garde, segments
garde()
tous = segments()
noms = sorted({s["file"] for s in tous})[part::parts]
manifest = TMP / "manifest.json"
manifest.write_text(json.dumps({"segments": [s for s in tous if s["file"] in set(noms)]}))
source = [] if lot == "archive" else ["--archive", "/nul/a.csv"]
out = TMP / "p.json"
r = subprocess.run([str(ROOT / "api/.venv/bin/python"), "-W", "ignore", "-m",
                    "antenly_api.segmentation.segmenter", "--manifest", str(manifest),
                    "--audio-root", str(CORPUS), *source, "--cache", str(TMP / "cache"),
                    "--jobs", "4", "--out", str(out)], cwd=ROOT / "api", capture_output=True, text=True)
if not out.is_file():
    sys.exit(f"RuntimeError: passe code {r.returncode}")
d = json.loads(out.read_text())

stem = lambda f: f.split("/")[-1].rsplit(".", 1)[0]
groupes = {}
if lot == "archive":
    for ligne in (ROOT / "data/corpus/preannotation/full-v1/segments.csv").read_text().splitlines()[1:]:
        col = ligne.split(",")
        if col[10] == "repeat":
            groupes[stem(col[2]), round(float(col[4]) * 1000)] = col[11].rsplit("-", 1)[-1]


def modele(spans, s, e):
    part_ = Counter()
    for a, b, label in spans:
        part_[label] += max(0, min(b, e) - max(a, s))
    return part_.most_common(1)[0][0]


fichiers, evenements, comptes = [], [], Counter(fichiers=len(noms))
for i, f in enumerate(sorted(d["timeline"])):
    fichiers.append(stem(f))
    for row in d["events"].get(f, []):
        if len(row) != 4:
            continue
        s, e, label, _ = row
        entendu = modele(d["timeline"][f], s, e)
        groupe = groupes.get((stem(f), s), "na")
        evenements.append(f"{i}-{s}-{e}-{label}-{entendu}-{groupe}")
        comptes[f"{label} {entendu} {'court' if e - s < 1000 else 'long'}"] += 1
    comptes["reconnus"] += len(d["repeats"].get(f, []))
comptes["evenements_ajoutes"] = len(evenements)
RES.mkdir(parents=True, exist_ok=True)
(RES / f"liste-{lot}-{part}.json").write_text(json.dumps({"lot": lot, "part": part, "comptes": dict(comptes)}))
PRIVE.mkdir(parents=True, exist_ok=True)
(PRIVE / "liste.json").write_text(json.dumps({"fichiers": fichiers, "evenements": evenements}))
