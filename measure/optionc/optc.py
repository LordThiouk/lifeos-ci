"""Événements ajoutés avec la taille de leur groupe et la durée du fichier (option C, règle des bords).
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

sys.path.insert(0, str(ROOT / "api/src"))
import numpy as np
from antenly_api.segmentation import segmenter as S
parole, fprint, engine = S.preannot_modules()


def occurrences(chemin):
    prints = fprint.get_prints(chemin, str(TMP / "cache"))
    if prints.n_frames <= 0 or len(prints.hashes) == 0:
        return []
    flux = engine.Stream(fid=str(chemin), fps=S.FPS, n_frames=int(prints.n_frames), hashes=prints.hashes,
                         anchors=prints.anchors.astype(np.int64), dur_s=float(prints.dur_s))
    return [(round(o.a0 * S.FRAME_MS), round(o.a1 * S.FRAME_MS), len(c.occurrences), i)
            for i, c in enumerate(engine.self_repeats([flux], fps=S.FPS)) for o in c.occurrences]


def modele(spans, s, e):
    part_ = Counter()
    for a, b, label in spans:
        part_[label] += max(0, min(b, e) - max(a, s))
    return part_.most_common(1)[0][0]


rang = {f: i for i, f in enumerate(sorted({s["file"] for s in tous}))}
evenements, infos, comptes = [], [], Counter(fichiers=len(noms))
for f in sorted(d["timeline"]):
    duree = max(b for _, b, _ in d["timeline"][f])
    for a, b, _ in d["repeats"].get(f, []):
        if b - a < 1000:
            comptes["reconnus_courts"] += 1
            comptes["reconnus_courts_au_bord"] += a <= 100 or b >= duree - 100
    ajoutes = [r for r in d["events"].get(f, []) if len(r) == 4]
    if not ajoutes:
        continue
    occ = occurrences(CORPUS / f)
    for s, e, label, _ in ajoutes:
        recouvre, n, g = max(((min(b, e) - max(a, s), n, g) for a, b, n, g in occ), default=(0, 0, 0))
        if recouvre <= 0:
            n = 0
            comptes["sans_groupe"] += 1
        evenements.append(f"{rang[f]}-{s}-{e}")
        infos.append(f"{label}-{modele(d['timeline'][f], s, e)}-{n}-{g}-{duree}")
comptes["evenements_ajoutes"] = len(evenements)
RES.mkdir(parents=True, exist_ok=True)
(RES / f"optc-{part}.json").write_text(json.dumps({"part": part, "comptes": dict(comptes)}))
PRIVE.mkdir(parents=True, exist_ok=True)
(PRIVE / "liste.json").write_text(json.dumps({"evenements": evenements, "infos": infos}))
