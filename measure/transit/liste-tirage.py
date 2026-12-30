"""Liste à télécharger : le seul fichier à faire transiter."""
import os
from pathlib import Path

(Path(os.environ["CIBLE"]) / "liste-tirage.txt").write_text("sondage-2026-12-27/tirage/tirage.json\n")
