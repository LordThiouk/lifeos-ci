"""Données et découpage du banc : fichiers d'entraînement seulement, plis par fichier. numpy seul."""
import json, os
from pathlib import Path


ROOT = Path(os.environ["CIBLE"])
LOTS = ROOT / "data/annotation/fr04-lots"
CORPUS = Path(os.environ.get("CORPUS_DIR", "/nul"))
W = Path(os.environ.get("BANC_TMP", "/tmp/wd"))
RES = Path(os.environ.get("RESULT_DIR", "/tmp/res"))
PRIVE = Path(os.environ.get("PRIVE_DIR", "/tmp/prive"))
PRD = ("parole", "musique", "pub", "jingle")
CLASSES = PRD + ("silence", "autre")
SEED, K, CIBLE_DB = 20261102, 5, -20.0


def segments():
    split = json.loads((LOTS / "split.json").read_text())["files"]
    out, vus = [], set()
    for name, extra in (("manifest-review-750-r2.json", False), ("train-extra/manifest-train-extra.json", True)):
        for s in json.loads((LOTS / name).read_text())["segments"]:
            if split[s["file"]] != "train":
                continue
            assert s["id"] not in vus
            vus.add(s["id"])
            out.append({k: s.get(k) for k in ("id", "file", "station", "start_ms", "end_ms", "class", "source_class", "emission_type", "overlap_music_speech")} | {"extra": extra})
    lim = int(os.environ.get("MESURE_LIMIT", "0"))
    if lim:
        garde = sorted({s["file"] for s in out})[:: max(1, 134 // lim)][:lim]
        out = [s for s in out if s["file"] in garde]
    return out


def fichiers():
    return sorted({s["file"] for s in segments()})


def plis(segs):
    import numpy as np
    """Mêmes plis que la référence : graine, station, fichier entier."""
    out = {}
    for st in sorted({s["station"] for s in segs}):
        fs = sorted({s["file"] for s in segs if s["station"] == st})
        for i, j in enumerate(np.random.default_rng(SEED).permutation(len(fs))):
            out[fs[j]] = i % K
    return out


def cle(f):
    return f.split("/")[-1]


def garde():
    """Aucun fichier hors entraînement ne doit exister sur la machine."""
    split = json.loads((LOTS / "split.json").read_text())["files"]
    la = [str(p.relative_to(CORPUS)) for p in CORPUS.rglob("*.opus")]
    assert la and all(split.get(f) == "train" for f in la), "fichier hors entraînement présent"
    return len(la)


if __name__ == "__main__":  # liste à télécharger : entraînement seul
    (ROOT / "liste-train.txt").write_text("\n".join(fichiers()) + "\n")
    print(len(fichiers()), "fichiers d'entraînement listés")
