"""Liste à télécharger : fichiers d'entraînement (pour retrouver l'extrait) et les 6 fichiers neufs."""
import os, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
from commun import ROOT, fichiers

neufs = [f"sondage-2026-12-27/{s}.opus" for s in ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")]
(ROOT / "liste-sondage.txt").write_text("\n".join(fichiers() + neufs) + "\n")
print(len(fichiers()), "fichiers d'entraînement et", len(neufs), "neufs listés")
