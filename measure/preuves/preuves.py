"""Deux preuves sur le modèle livré, audio d'entraînement seul, traité comme un audio neuf.

A. Injection : un passage `autre` (réel annoté, ou bruit blanc) de 2 à 30 s entre deux
   extraits de même classe (parole ou musique), puis modèle livré et règle de blocs.
B. Passage sur les fichiers d'entraînement entiers : invariants de la règle de blocs.
Règles de lecture fixées avant le run : un passage injecté est « dit musique » si la musique
couvre plus de la moitié de sa durée ; un passage court est « gardé » si des événements ou
blocs `autre` couvrent au moins la moitié. Sortie : chiffres agrégés seulement."""
import json, os, subprocess, sys, tempfile
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
import multiprocessing as mp
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "banc"))
from commun import CORPUS, RES, ROOT, garde, segments
sys.path.insert(0, str(ROOT / "api/src"))
from antenly_api.annotation.models import ClassLabel
from antenly_api.segmentation import segmenter
from antenly_api.segmentation.blocks import RESIDUAL_SEGMENT_MS, Piece, build_blocks

SR, COTE_S, DUREES = 16000, 30, (2, 5, 9, 10, 30)
PRINCIPALES, RESIDUS = ("parole", "musique"), ("silence", "autre")
COEURS = int(os.environ.get("COEURS", "4"))
etape = lambda m: Path("/tmp/etape").write_text(m)


def pieces_de(path, nom, station):
    a = segmenter.analyse_file(path, station=station, file_name=nom, archive_path="/nul/a.csv")
    return [Piece(s.start_ms, s.end_ms, s.label) for s in a.spans]


def couverture(rows, debut, fin, label):
    return sum(max(0, min(p.end_ms, fin) - max(p.start_ms, debut)) for p in rows if p.label.value == label) / (fin - debut)


def extrait(s):
    pcm = segmenter.decode_16k(CORPUS / s["file"], start_s=s["start_ms"] / 1000, dur_s=(s["end_ms"] - s["start_ms"]) / 1000)
    return np.asarray(pcm, dtype=np.float32)


def longueur(x, secondes):
    n = secondes * SR
    return np.tile(x, int(np.ceil(n / len(x))))[:n]


def ecrire(path, x):
    brut = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", str(path)], input=brut, check=True)


def injection(job):
    hote, autre, source, secondes = job
    if source == "bruit_blanc":
        milieu = (np.random.default_rng(secondes).standard_normal(secondes * SR) * 0.1).astype(np.float32)
    else:
        milieu = longueur(extrait(autre), secondes)
    bord = extrait(hote)
    x = np.concatenate([longueur(bord, COTE_S), milieu, longueur(bord, COTE_S)])
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "essai.wav"
        ecrire(p, x)
        rows = pieces_de(p, "essai.wav", hote["station"])
    debut, fin = COTE_S * 1000, (COTE_S + secondes) * 1000
    blocs, evenements = build_blocks(rows)
    vus = list(evenements) + [b for b in blocs if b.label is ClassLabel.AUTRE]
    brut = couverture(rows, debut, fin, "autre")
    return {"source": source, "hote": hote["class"], "secondes": secondes,
            "dit_musique": couverture(rows, debut, fin, "musique") > 0.5,
            "bloc_musique": couverture(blocs, debut, fin, "musique") > 0.5,
            "vu_autre": couverture(vus, debut, fin, "autre") >= 0.5 if brut else False,
            "dit": max(("parole", "musique", "pub", "jingle", "silence", "autre"), key=lambda c: couverture(rows, debut, fin, c))}


def suites_residuelles(rows):
    i = 0
    while i < len(rows):
        if rows[i].label.value not in RESIDUS:
            i += 1
            continue
        j = i
        while j + 1 < len(rows) and rows[j + 1].label.value in RESIDUS:
            j += 1
        yield rows[i].start_ms, rows[j].end_ms
        i = j + 1


def fichier(job):
    nom, station, annotes = job
    rows = pieces_de(CORPUS / nom, nom, station)
    blocs, evenements = build_blocks(rows)
    c = Counter()
    c["fichiers"] += 1
    c["ms_modele"] += sum(p.end_ms - p.start_ms for p in rows)
    c["ms_blocs"] += sum(b.end_ms - b.start_ms for b in blocs)
    c["blocs"] += len(blocs)
    c["evenements"] += len(evenements)
    c["voisins_de_meme_classe"] += sum(a.label is b.label for a, b in zip(blocs, blocs[1:]))
    c["blocs_residuels_de_moins_de_10_s"] += sum(b.label.value in RESIDUS and b.end_ms - b.start_ms < RESIDUAL_SEGMENT_MS and len(blocs) > 1 for b in blocs)
    for a, b in suites_residuelles(rows):
        long = b - a >= RESIDUAL_SEGMENT_MS
        c["residus_de_10_s_ou_plus" if long else "residus_de_moins_de_10_s"] += 1
        if long:
            c["residus_de_10_s_ou_plus_en_segment"] += any(x.label.value in RESIDUS and x.start_ms <= a and x.end_ms >= b for x in blocs)
        else:
            c["residus_courts_qui_coupent_un_bloc"] += any(a < x.end_ms < b for x in blocs[:-1])
    for p in rows:
        if p.label is ClassLabel.SILENCE and p.end_ms - p.start_ms >= RESIDUAL_SEGMENT_MS:
            c["silences_de_10_s_ou_plus"] += 1
            c["silences_de_10_s_ou_plus_en_segment_silence"] += any(x.label is ClassLabel.SILENCE and x.start_ms <= p.start_ms and x.end_ms >= p.end_ms for x in blocs)
        c["passages_pub_ou_jingle"] += p.label.value in ("pub", "jingle")
    c["pub_ou_jingle_absorbes"] += sum(e.label.value in ("pub", "jingle") for e in evenements)
    autres = Counter()
    for s in annotes:
        if s["class"] == "autre":
            d = s["end_ms"] - s["start_ms"]
            lot = "10_s_ou_plus" if d >= RESIDUAL_SEGMENT_MS else "moins_de_10_s"
            autres[f"{lot}, annotes"] += 1
            autres[f"{lot}, dits_musique"] += couverture(rows, s["start_ms"], s["end_ms"], "musique") > 0.5
            autres[f"{lot}, dits_autre"] += couverture(rows, s["start_ms"], s["end_ms"], "autre") >= 0.5
    return c, autres


def choisir(S, classe, station):
    q = [s for s in S if s["class"] == classe and s["station"] == station]
    return max(q, key=lambda s: (s["end_ms"] - s["start_ms"], s["id"])) if q else None


def main():
    n = garde()
    S = segments()
    presents = {s["file"] for s in S if (CORPUS / s["file"]).is_file()}
    S = [s for s in S if s["file"] in presents]
    stations = sorted({s["station"] for s in S})
    autres = sorted((s for s in S if s["class"] == "autre" and s["end_ms"] - s["start_ms"] >= 1000), key=lambda s: (s["start_ms"] - s["end_ms"], s["id"]))
    jobs = []
    for k, st in enumerate(stations):
        for classe in PRINCIPALES:
            hote = choisir(S, classe, st)
            if hote is None:
                continue
            for d in DUREES:
                jobs.append((hote, None, "bruit_blanc", d))
                if autres:
                    jobs.append((hote, autres[k % len(autres)], "autre_reel", d))
    out = {"fichiers": n, "essais_prevus": len(jobs), "autre_reels_disponibles": len(autres)}
    RES.mkdir(parents=True, exist_ok=True)
    save = lambda: (RES / "preuves.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
    ctx = mp.get_context("spawn")
    essais = []
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        for i, r in enumerate(pool.map(injection, jobs)):
            essais.append(r)
            etape(f"essais {i + 1} sur {len(jobs)}")
    table = {}
    for source in ("autre_reel", "bruit_blanc"):
        for hote in PRINCIPALES:
            for d in DUREES:
                q = [e for e in essais if (e["source"], e["hote"], e["secondes"]) == (source, hote, d)]
                if q:
                    table[f"{source}, dans {hote}, {d} s"] = {"essais": len(q), "dits_musique": sum(e["dit_musique"] for e in q),
                        "bloc_reste_musique": sum(e["bloc_musique"] for e in q), "vus_autre": sum(e["vu_autre"] for e in q),
                        "classe_dite": dict(Counter(e["dit"] for e in q))}
    longs, courts = [e for e in essais if e["secondes"] >= 10], [e for e in essais if e["secondes"] < 10]
    out["injection"] = {"detail": table,
                        "10_s_ou_plus": {"essais": len(longs), "dits_musique": sum(e["dit_musique"] for e in longs), "vus_autre": sum(e["vu_autre"] for e in longs)},
                        "moins_de_10_s": {"essais": len(courts), "dits_musique": sum(e["dit_musique"] for e in courts), "vus_autre": sum(e["vu_autre"] for e in courts)}}
    save()
    par = {}
    for s in S:
        par.setdefault(s["file"], []).append(s)
    total, annotes, pannes = Counter(), Counter(), Counter()
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        fu = [pool.submit(fichier, (f, q[0]["station"], q)) for f, q in sorted(par.items())]
        for i, f in enumerate(fu):
            try:
                c, a = f.result()
                total.update(c)
                annotes.update(a)
            except Exception as e:
                pannes[type(e).__name__] += 1
            etape(f"fichiers {i + 1} sur {len(fu)} pannes {sum(pannes.values())}")
    out["passage_entrainement"] = dict(total) | {"pannes": dict(pannes)}
    out["autre_annotes_des_fichiers"] = dict(annotes)
    out["termine"] = True
    save()


if __name__ == "__main__":
    main()
