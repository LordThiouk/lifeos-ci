"""Liste à télécharger : les seuls fichiers tenus à l'écart qui portent des segments relus."""
import json, os
from pathlib import Path

ROOT = Path(os.environ["CIBLE"])
LOTS = ROOT / "data/annotation/fr04-lots"
MANIFESTE = LOTS / "manifest-review-750-r2.json"


def retenus():
    split = json.loads((LOTS / "split.json").read_text())["files"]
    out = [s for s in json.loads(MANIFESTE.read_text())["segments"] if split[s["file"]] == "test" and s["status"] == "reviewed"]
    lim = int(os.environ.get("MESURE_LIMIT", "0"))  # essai à blanc avec du son synthétique seulement
    if lim:
        fin = {}
        for s in out:
            fin[s["file"]] = max(fin.get(s["file"], 0), s["end_ms"])
        garde = sorted(fin, key=lambda f: (fin[f], f))[:lim]
        out = [s for s in out if s["file"] in garde]
    return out


if __name__ == "__main__":
    fichiers = sorted({s["file"] for s in retenus()})
    (ROOT / "liste-epreuve.txt").write_text("\n".join(fichiers) + "\n")
    print(len(fichiers), "fichiers listés")
