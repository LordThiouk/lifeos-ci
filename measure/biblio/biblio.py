"""Une station par part : (1) les événements de moins de 1 s viennent-ils d'une occurrence brute plus longue ?
(2) combien de fois les événements de 1 s et plus sont répétés si l'on compte sur toute la station.
Seuls des comptes sortent. Aucun identifiant, aucun temps."""
import json, os, re, subprocess, sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

import numpy as np

ROOT = Path(os.environ["CIBLE"])
sys.path.insert(0, str(ROOT / "api/src"))
from antenly_api.segmentation import segmenter as S
parole, fprint, engine = S.preannot_modules()


def secondes(nom):
    t = re.search(r"(\d{8}T\d{6})Z", Path(nom).name).group(1)
    return datetime.strptime(t, "%Y%m%dT%H%M%S").replace(tzinfo=timezone.utc).timestamp()


def bibliotheque(fichiers, chemin, cache, max_group):
    """Contenus répétés sur toute la station, horodatages absolus (méthode de rep.py)."""
    origine = min(secondes(f) for f in fichiers)
    flux, decal = [], {}
    for f in fichiers:
        p = fprint.get_prints(chemin(f), cache)
        if p.n_frames <= 0 or len(p.hashes) == 0:
            continue
        d = int(np.rint((secondes(f) - origine) * S.FPS))
        decal[f] = d * S.FRAME_MS
        flux.append(engine.Stream(fid=f, fps=S.FPS, n_frames=d + int(p.n_frames), hashes=p.hashes,
                                  anchors=p.anchors.astype(np.int64) + d, dur_s=float(p.dur_s)))
    groupes = [[(o.a0 * S.FRAME_MS, o.a1 * S.FRAME_MS) for o in c.occurrences]
               for c in engine.self_repeats(flux, fps=S.FPS, max_group=max_group)]
    return groupes, decal


def compte(groupes, s, e):
    """Taille du plus grand groupe dont une occurrence couvre au moins la moitié de [s, e)."""
    return max((len(g) for g in groupes if any(2 * (min(b, e) - max(a, s)) >= e - s for a, b in g)), default=0)


def main():
    CORPUS, RES = Path(os.environ["CORPUS_DIR"]), Path(os.environ["RESULT_DIR"])
    TMP = Path(os.environ["BANC_TMP"])
    part = int(sys.argv[2])
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
    from commun import garde, segments
    garde()
    tous = segments()
    station = sorted({s["station"] for s in tous})[part]
    noms = sorted({s["file"] for s in tous if s["station"] == station})
    manifest = TMP / "manifest.json"
    manifest.write_text(json.dumps({"segments": [s for s in tous if s["file"] in set(noms)]}))
    out, cache = TMP / "p.json", str(TMP / "cache")
    r = subprocess.run([str(ROOT / "api/.venv/bin/python"), "-W", "ignore", "-m",
                        "antenly_api.segmentation.segmenter", "--manifest", str(manifest),
                        "--audio-root", str(CORPUS), "--archive", "/nul/a.csv", "--cache", cache,
                        "--jobs", "4", "--out", str(out)], cwd=ROOT / "api", capture_output=True, text=True)
    if not out.is_file():
        sys.exit(f"RuntimeError: passe code {r.returncode}")
    d = json.loads(out.read_text())

    c = Counter(fichiers=len(noms), heures=round(sum(max(b for _, b, _ in t) for t in d["timeline"].values()) / 3.6e6))
    longs = []
    for f in sorted(d["timeline"]):
        ajoutes = [x for x in d["events"].get(f, []) if len(x) == 4]
        brutes = [(o.start_ms, o.end_ms) for o in S.repetition_segments(CORPUS / f, cache)]
        for a, b in brutes:
            c["brutes"] += 1
            c["brutes_moins_de_3s"] += b - a < 2900
        for s, e, _, _ in ajoutes:
            if e - s >= 1000:
                longs.append((f, s, e))
                continue
            c["courts"] += 1
            larges = [(a, b) for a, b in brutes if b - a >= 2900 and a <= s + 20 and b >= e - 20]
            c["courts_dans_une_occurrence_de_3s_ou_plus"] += bool(larges)
            # reste : une autre occurrence brute, commencée après, recouvre le reste de la grande
            c["courts_colles_a_une_autre_occurrence"] += any(
                (abs(x - e) <= 20 or abs(y - s) <= 20) for x, y in brutes)
    c["longs"] = len(longs)
    for mg in (engine.MAX_GROUP, 64):
        groupes, decal = bibliotheque(noms, lambda f: CORPUS / f, cache, mg)
        c[f"g{mg}_groupes"] = len(groupes)
        for f, s, e in longs:
            n = compte(groupes, decal[f] + s, decal[f] + e)
            for seuil in (2, 3, 6, 10):
                c[f"g{mg}_n{seuil}"] += n >= seuil
                c[f"g{mg}_n{seuil}_10s_ou_moins"] += n >= seuil and e - s <= 10000
    RES.mkdir(parents=True, exist_ok=True)
    (RES / f"biblio-{part}.json").write_text(json.dumps({"part": part, "comptes": dict(c)}))


if __name__ == "__main__":
    main()
