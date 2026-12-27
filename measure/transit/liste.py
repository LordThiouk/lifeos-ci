"""Liste à télécharger : les seuls fichiers à faire transiter."""
import os
from pathlib import Path

noms = [f"sondage-2026-12-27/tirage/{n}" for n in ("page.html", "extrait-3.mp3", "extrait-3-avec-contexte.mp3")]
(Path(os.environ["CIBLE"]) / "liste-transit.txt").write_text("\n".join(noms) + "\n")
