"""Analyse d'une séance de sondage avec l'évaluateur du dépôt cible, appelé tel quel.
Ne sortent que ses rapports de chiffres agrégés."""
import json, os, subprocess, sys
from pathlib import Path

ROOT = Path(os.environ["CIBLE"])
tirage = Path(os.environ["CORPUS_DIR"]) / "sondage-2026-12-27/tirage/tirage.json"
reponses = ROOT / "data/annotation/fr04-lots/manifest-test-continu-v1.json"
commun = ["--protocole=sondage", "--manifest", str(reponses), "--predictions", str(tirage)]
runs = {
    "segmentation": ["antenly_api.eval.segmentation", "--split=test", "--unit=airtime", "--per-class",
                     "--per-station", "--overlap-flag", *commun],
    "frontieres": ["antenly_api.eval.boundaries", "--tolerance=2s", *commun],
}
out = {}
for nom, args in runs.items():
    r = subprocess.run([str(ROOT / "api/.venv/bin/python"), "-m", *args], cwd=ROOT / "api",
                       capture_output=True, text=True)
    try:
        out[nom] = {"code": r.returncode, "rapport": json.loads(r.stdout)}
    except json.JSONDecodeError:
        sys.exit(f"RuntimeError: {nom} code {r.returncode}")
res = Path(os.environ["RESULT_DIR"])
res.mkdir(parents=True, exist_ok=True)
(res / "analyse.json").write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")))
