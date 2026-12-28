"""Liste à télécharger : le tirage scellé seul, sans audio."""
import os
from pathlib import Path

(Path(os.environ["CIBLE"]) / "liste-analyse.txt").write_text("sondage-2026-12-27/tirage/tirage.json\n")
