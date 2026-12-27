"""Deux preuves sur le modèle livré, audio d'entraînement seul, traité comme un audio neuf.

A. Injection : un passage `autre` (réel annoté, ou bruit blanc) de 2 à 30 s entre deux
   extraits de même classe (parole ou musique), puis modèle livré et règle de blocs.
B. Passage sur les fichiers d'entraînement entiers : invariants de la règle de blocs.
Règles de lecture fixées avant le run : un passage injecté est « dit musique » si la musique
couvre plus de la moitié de sa durée ; un passage court est « gardé » si des événements ou
blocs `autre` couvrent au moins la moitié.
Règle ajoutée le 2026-12-27 avant ce run (décision de Papa) : un extrait `autre` annoté dont le
niveau efficace est sous `AUDIBLE_DB` (-40 dBFS) compte comme silence, pas comme `autre`. Il
n'entre pas dans le score d'ISC-8 ; il est injecté à part, à titre de contrôle.
Silences : chaque fichier est lu avec et sans la règle « silence audible -> autre ».
Sortie : chiffres agrégés seulement."""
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


_AVANT = []  # spans tels qu'ils étaient avant la règle « silence audible -> autre »
_REGLE = segmenter.keep_audible_as_autre


def _capte(spans, rms):
    _AVANT[:] = [Piece(s.start_ms, s.end_ms, s.label) for s in spans]
    return _REGLE(spans, rms)


segmenter.keep_audible_as_autre = _capte


def niveau_db(s):
    rms, _flat, _low = segmenter.frame_stats(segmenter.to_8k(extrait(s)))
    return float(10 * np.log10(np.mean(np.square(rms, dtype=np.float64)) + 1e-18))


def plus_longue(rows, debut, fin, labels):
    """Plus longue suite contiguë de ces classes qui touche l'intervalle injecté (ms)."""
    mieux, a, b = 0, None, None
    for p in list(rows) + [None]:
        if p is not None and p.label.value in labels and (b is None or p.start_ms == b):
            a, b = (p.start_ms if a is None else a), p.end_ms
            continue
        if a is not None and a < fin and b > debut:
            mieux = max(mieux, b - a)
        a, b = (p.start_ms, p.end_ms) if p is not None and p.label.value in labels else (None, None)
    return mieux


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
            "segment_autre": couverture([b for b in blocs if b.label is ClassLabel.AUTRE], debut, fin, "autre") >= 0.5,
            "ms_residuel": plus_longue(rows, debut, fin, RESIDUS),
            "ms_autre": plus_longue(rows, debut, fin, ("autre",)),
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
    avant = list(_AVANT)
    blocs, evenements = build_blocks(rows)
    blocs_avant, _ = build_blocks(avant)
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
    for lot, q in (("avant", avant), ("apres", rows)):
        c[f"ms_silence_{lot}"] += sum(p.end_ms - p.start_ms for p in q if p.label is ClassLabel.SILENCE)
    for p in avant:
        if p.label is ClassLabel.SILENCE and p.end_ms - p.start_ms >= RESIDUAL_SEGMENT_MS:
            c["silences_modele_10_s_avant_la_regle"] += 1
            c["silences_modele_10_s_restes_silence"] += couverture(rows, p.start_ms, p.end_ms, "silence") >= 0.5
            c["silences_modele_10_s_passes_en_autre"] += couverture(rows, p.start_ms, p.end_ms, "autre") >= 0.5
    for s in annotes:
        if s["class"] != "silence":
            continue
        a, b = s["start_ms"], s["end_ms"]
        lot = "annotes_silence_10_s_ou_plus" if b - a >= RESIDUAL_SEGMENT_MS else "annotes_silence_moins_de_10_s"
        c[f"{lot}, total"] += 1
        for quand, q, bl in (("avant", avant, blocs_avant), ("apres", rows, blocs)):
            c[f"{lot}, dits_silence_{quand}"] += couverture(q, a, b, "silence") >= 0.5
            c[f"{lot}, dits_autre_{quand}"] += couverture(q, a, b, "autre") >= 0.5
            c[f"{lot}, en_segment_silence_{quand}"] += couverture([x for x in bl if x.label is ClassLabel.SILENCE], a, b, "silence") >= 0.5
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
    niveaux = {s["id"]: niveau_db(s) for s in autres}
    sous = [s for s in autres if niveaux[s["id"]] < segmenter.AUDIBLE_DB]
    autres = [s for s in autres if niveaux[s["id"]] >= segmenter.AUDIBLE_DB]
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
                if sous:
                    jobs.append((hote, sous[k % len(sous)], "sous_le_seuil_controle", d))
    out = {"fichiers": n, "essais_prevus": len(jobs), "autre_reels_disponibles": len(autres),
           "seuil_dbfs": segmenter.AUDIBLE_DB, "autre_ecartes_sous_le_seuil": len(sous),
           "autre_reels_distincts_injectes": len({j[1]["id"] for j in jobs if j[2] == "autre_reel"})}
    RES.mkdir(parents=True, exist_ok=True)
    save = lambda: (RES / "preuves.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
    ctx = mp.get_context("spawn")
    essais = []
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        for i, r in enumerate(pool.map(injection, jobs)):
            essais.append(r)
            etape(f"essais {i + 1} sur {len(jobs)}")
    table = {}
    for source in ("autre_reel", "bruit_blanc", "sous_le_seuil_controle"):
        for hote in PRINCIPALES:
            for d in DUREES:
                q = [e for e in essais if (e["source"], e["hote"], e["secondes"]) == (source, hote, d)]
                if q:
                    table[f"{source}, dans {hote}, {d} s"] = {"essais": len(q), "dits_musique": sum(e["dit_musique"] for e in q),
                        "bloc_reste_musique": sum(e["bloc_musique"] for e in q), "vus_autre": sum(e["vu_autre"] for e in q),
                        "en_segment_autre": sum(e["segment_autre"] for e in q),
                        "classe_dite": dict(Counter(e["dit"] for e in q))}
    durees = {f"{source}, {d} s": {"residuel_ms": sorted(e["ms_residuel"] for e in q), "autre_ms": sorted(e["ms_autre"] for e in q)}
              for source in ("autre_reel", "bruit_blanc", "sous_le_seuil_controle") for d in (9, 10)
              if (q := [e for e in essais if (e["source"], e["secondes"]) == (source, d)])}
    score = [e for e in essais if e["source"] != "sous_le_seuil_controle"]
    longs, courts = [e for e in score if e["secondes"] >= 10], [e for e in score if e["secondes"] < 10]
    out["injection"] = {"detail": table, "durees_detectees_9_et_10_s": durees,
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
