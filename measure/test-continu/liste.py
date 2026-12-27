"""Liste à télécharger : les seuls fichiers candidats au jeu test continu."""
import os, subprocess, sys
from pathlib import Path

racine = Path(os.environ["CIBLE"])
subprocess.run([sys.executable, str(racine / "scripts/corpus/tirage_continu.py"), "--list", str(racine / "liste-test.txt")], check=True)
