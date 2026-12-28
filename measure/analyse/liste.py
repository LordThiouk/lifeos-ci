"""Liste à télécharger : le tirage scellé et les six heures d'écoute."""
import os
from pathlib import Path

B = "sondage-2026-12-27"
fichiers = [f"{B}/tirage/tirage.json"] + [
    f"{B}/{s}.opus" for s in ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")]
(Path(os.environ["CIBLE"]) / "liste-analyse.txt").write_text("\n".join(fichiers) + "\n")
