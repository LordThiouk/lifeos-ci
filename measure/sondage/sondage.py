"""Tirage du sondage d'écoute et extrait à réécouter. Audio et détails : dossier privé seulement.
Ne sortent que des chiffres agrégés."""
import json, subprocess, sys, time
from pathlib import Path

ici = Path(__file__).resolve().parent
sys.path.insert(0, str(ici.parent / "preuves"))
import preuves as P  # même liste d'extraits et même numérotation que le diagnostic
from commun import CORPUS, PRIVE, RES, ROOT, segments
from antenly_api.segmentation import segmenter

NUMERO = 3
sys.path.insert(0, str(ROOT / "scripts/corpus"))
import sondage_tirage


def mp3(source, debut_ms, fin_ms, sortie):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{max(0, debut_ms) / 1000:.3f}", "-t",
                    f"{(fin_ms - max(0, debut_ms)) / 1000:.3f}", "-i", str(source), "-ac", "1",
                    "-ar", "44100", "-b:a", "96k", "-map_metadata", "-1", str(sortie)], check=True)


def main():
    depot = PRIVE / "depot"
    depot.mkdir(parents=True, exist_ok=True)
    RES.mkdir(parents=True, exist_ok=True)

    P.etape("extrait")
    S = [s for s in segments() if (CORPUS / s["file"]).is_file()]
    autres = sorted((s for s in S if s["class"] == "autre" and s["end_ms"] - s["start_ms"] >= 1000),
                    key=lambda s: (s["start_ms"] - s["end_ms"], s["id"]))
    niveaux = {s["id"]: P.niveau_db(s) for s in autres}
    autres = [s for s in autres if niveaux[s["id"]] >= segmenter.AUDIBLE_DB]
    a = autres[NUMERO]
    duree, niveau = a["end_ms"] - a["start_ms"], round(niveaux[a["id"]], 1)
    assert abs(duree - 3860) <= 20 and abs(niveau + 16.8) <= 0.2, "extrait différent de celui du diagnostic"
    mp3(CORPUS / a["file"], a["start_ms"], a["end_ms"], depot / "extrait-3.mp3")
    mp3(CORPUS / a["file"], a["start_ms"] - 8000, a["end_ms"] + 8000, depot / "extrait-3-avec-contexte.mp3")
    voisins = sorted((s for s in S if s["file"] == a["file"]), key=lambda s: s["start_ms"])
    (depot / "extrait-3.json").write_text(json.dumps(
        {"extrait": a, "segments_du_fichier": voisins}, ensure_ascii=False, indent=1), encoding="utf-8")

    P.etape("tirage")
    t = time.monotonic()
    heures = [{"station": s, "file": f"sondage-2026-12-27/{s}.opus", "start_ms": 120_000}
              for s in sondage_tirage.STATIONS]
    bilan = sondage_tirage.build(heures, CORPUS, depot)
    for reste in depot.glob("aucune-archive*"):
        reste.unlink()
    (RES / "sondage.json").write_text(json.dumps(
        {**bilan, "extrait_3_ms": duree, "extrait_3_dbfs": niveau,
         "minutes_tirage": round((time.monotonic() - t) / 60, 1)}))


if __name__ == "__main__":
    main()
