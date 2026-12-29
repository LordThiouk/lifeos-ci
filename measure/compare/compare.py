"""Sortie du segmenteur avant / après un commit, sur les mêmes fichiers, même machine.
Tout doit être identique hors le champ ajouté `absorbed`. Ne sortent que des comptes."""
import json, os, subprocess, sys
from collections import Counter
from pathlib import Path

ROOT, AVANT = Path(os.environ["CIBLE"]), Path(os.environ["AVANT"])
CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
TMP = Path(os.environ["BANC_TMP"])
NOUVEAU, CHEMINS = "absorbed", ("manifest", "audio_root", "ina_archive")
lot, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])

if lot == "train":
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
    from commun import garde, segments
    garde()
    tous = segments()
else:  # les six heures d'écoute : comparaison d'identité seulement, aucune réponse lue
    tous = [{"id": s, "file": f"sondage-2026-12-27/{s}.opus", "station": s,
             "start_ms": 120_000, "end_ms": 3_720_000}
            for s in ("afiafm", "lovefm", "rfm", "rtsmatam", "sudfm", "zikfm")]
noms = sorted({s["file"] for s in tous})[part::parts]
manifest = TMP / "manifest.json"
manifest.write_text(json.dumps({"segments": [s for s in tous if s["file"] in set(noms)]}))


def passe(racine, nom):
    out = TMP / f"{nom}.json"
    r = subprocess.run(
        [str(racine / "api/.venv/bin/python"), "-W", "ignore", "-m", "antenly_api.segmentation.segmenter",
         "--manifest", str(manifest), "--audio-root", str(CORPUS), "--archive", "/nul/a.csv",
         "--cache", str(TMP / f"cache-{nom}"), "--jobs", "4", "--out", str(out)],
        cwd=racine / "api", capture_output=True, text=True)
    if not out.is_file():
        sys.exit(f"RuntimeError: passe {nom} code {r.returncode}")
    Path("/tmp/etape").write_text(f"passe {nom} faite")
    return json.loads(out.read_text())


a, b = passe(AVANT, "avant"), passe(ROOT, "apres")
cles = sorted((set(a) | set(b)) - {NOUVEAU, *CHEMINS})


def ecarts(k):
    x, y = a.get(k), b.get(k)
    if isinstance(x, dict) and isinstance(y, dict):
        return sum(x.get(f) != y.get(f) for f in set(x) | set(y))
    if isinstance(x, list) and isinstance(y, list):
        return abs(len(x) - len(y)) + sum(i != j for i, j in zip(x, y))
    return int(x != y)


absorbes = [r for rows in b.get(NOUVEAU, {}).values() for r in rows]
res = {
    "lot": lot, "part": part, "fichiers": len(noms),
    "fichiers_traites_avant": a["files_processed"], "fichiers_traites_apres": b["files_processed"],
    "segments": sum(map(len, b["spans"].values())), "blocs": sum(map(len, b["blocks"].values())),
    "lignes": len(b["predictions"]), "cles_comparees": cles,
    "differences": {k: ecarts(k) for k in cles},
    "champ_absent_avant": NOUVEAU not in a,
    "absorbes": len(absorbes), "absorbes_par_raison": dict(Counter(r[3] for r in absorbes)),
    "absorbes_par_classe": dict(Counter(r[2] for r in absorbes)),
}
RES.mkdir(parents=True, exist_ok=True)
(RES / f"compare-{lot}-{part}.json").write_text(json.dumps(res, ensure_ascii=False, separators=(",", ":")))
