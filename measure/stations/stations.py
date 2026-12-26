"""Validation croisée stricte sur l'entraînement seul : fichier, jour ou station entière de côté.

Rien n'est livré. Sortie publique : chiffres agrégés, stations anonymes. Le détail va au dépôt privé."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "livre"))
from livre import *
import livre

DEUX = ("parole", "musique")
# nom -> (découpe, nom de station donné au modèle, étiquettes d'apprentissage, colonnes gardées)
REGLAGES = {
    "fichier, tel que livre": ("fichier", True, "corrigees", "tout"),
    "fichier, sans nom de station": ("fichier", False, "corrigees", "tout"),
    "jour entier de cote": ("jour", True, "corrigees", "tout"),
    "station entiere de cote": ("station", True, "corrigees", "tout"),
    "station entiere de cote, sans nom": ("station", False, "corrigees", "tout"),
    "fichier, etiquettes d'origine": ("fichier", True, "origine", "tout"),
    "fichier, yamnet seul": ("fichier", False, "corrigees", "yamnet"),
    "fichier, ina seul en entree": ("fichier", False, "corrigees", "ina"),
    "station de cote, yamnet seul": ("station", False, "corrigees", "yamnet"),
    "station de cote, ina seul en entree": ("station", False, "corrigees", "ina"),
}
jour = lambda f: f.split("_")[-1][:8]


def signal(x):
    """Niveau et équilibre des fréquences d'un extrait."""
    x = np.asarray(x, dtype=np.float64); p = np.abs(np.fft.rfft(x)) ** 2; h = np.fft.rfftfreq(len(x), 1 / 16000); t = p[h > 50].sum() + 1e-12
    c = np.cumsum(p) / (p.sum() + 1e-12)
    return {"db": round(10 * np.log10(np.mean(x * x) + 1e-12), 1), "crete_db": round(20 * np.log10(np.abs(x).max() + 1e-6), 1), "grave": round(float(p[(h > 50) & (h < 250)].sum() / t), 4),
            "aigu_4k": round(float(p[h > 4000].sum() / t), 5), "hz95": round(float(h[min(len(h) - 1, np.searchsorted(c, .95))])), "hz99": round(float(h[min(len(h) - 1, np.searchsorted(c, .99))]))}


def analyse(job):
    f, segs = job; a = segmenter.analyse_file(CORPUS / f, classify=False, with_yamnet=True, file_name=f, archive_path="/nul/a.csv"); x = segmenter.decode_16k(CORPUS / f); out = {}
    for s in segs:
        q = (s["start_ms"], s["end_ms"]); part = Counter()
        for b in a.ina_layer:
            part[b.label.value] += max(0, min(b.end_ms, q[1]) - max(b.start_ms, q[0]))
        out[s["id"]] = {"classifier_features": a.classification_features(*q), "yamnet_features": a.yamnet.window(*q).astype(float).tolist(), "voice_music_features": a.yamnet.voice_music(*q).tolist(),
                        "ina_autre_share": a.ina_autre_share(*q), "ina": part.most_common(1)[0][0] if part else "silence", "signal": signal(x[q[0] * 16:q[1] * 16])}
    return out


def pli(job):
    nom, cote = job; quoi, station, etiq, col = REGLAGES[nom]; S, L, G, O = pickle.loads((W / "donnees.pkl").read_bytes())
    tr = [s for s in S if G[quoi][s["file"]] != cote]; va = [s for s in S if G[quoi][s["file"]] == cote]
    assert not {s["file"] for s in tr} & {s["file"] for s in va}
    neutre = lambda q: np.zeros_like(np.asarray(q, dtype=float))
    def it(s):
        x = item(s | {"class": O.get(s["id"], s["class"]) if etiq == "origine" else s["class"]}, L[s["id"]], True, None)
        return x | ({"features": neutre(x["features"])} if col == "yamnet" else {"yamnet": None, "duo": None} if col == "ina" else {})
    art = classifier._build_artifact([it(s) for s in tr], seed=SEED, fit=classifier._fit_models([it(s) for s in tr], station_names=sorted({s["station"] for s in tr}) if station else [], seed=SEED))
    V = [it(s) for s in va]; pile = lambda n: np.vstack([v[n] for v in V]) if V[0][n] is not None else None
    pr = classifier.predict_artifact_batch(art, pile("features"), [s["station"] for s in va], pile("yamnet"), pile("duo"), [L[s["id"]]["ina_autre_share"] for s in va])
    return nom, {s["id"]: [p["predicted_class"], bool(p["overlap_music_speech"]), round(float(p["overlap_score"]), 3)] for s, p in zip(va, pr)}


def taux(l):
    return [sum(l), len(l), round(100 * sum(l) / len(l), 1) if l else None]


def bilan(S, r, O, lettre):
    """Extraits du banc seulement (pas les ajouts), Parole et Musique."""
    B = [s for s in S if not s["extra"]]; D = [s for s in B if s["class"] in DEUX]; ok = lambda s: r[s["id"]][0] == s["class"]; duree = lambda s: s["end_ms"] - s["start_ms"]
    f = [s for s in B if type(s["overlap_music_speech"]) is bool]; st = {q: taux([ok(s) for s in D if s["station"] == q]) for q in lettre}; T = [100 - v[2] for v in st.values() if v[1]]
    vieux = [s for s in B if O[s["id"]] in DEUX]
    return {"parole_et_musique": taux([ok(s) for s in D]), "rappel": {c: taux([ok(s) for s in B if s["class"] == c]) for c in CLASSES}, "contre_etiquettes_origine": taux([r[s["id"]][0] == O[s["id"]] for s in vieux]),
            "par_station": {lettre[q]: v for q, v in st.items()}, "ecart_points": round(max(T) - min(T), 1), "moins_de_8_s": taux([ok(s) for s in D if duree(s) < 8000]), "au_moins_15_s": taux([ok(s) for s in D if duree(s) >= 15000]),
            "confusion": {c: dict(Counter(r[s["id"]][0] for s in D if s["class"] == c)) for c in DEUX},
            "drapeau": {"rappel": taux([r[s["id"]][1] for s in f if s["overlap_music_speech"]]), "fausses_alertes": taux([r[s["id"]][1] for s in f if not s["overlap_music_speech"]])}}


def main():
    n = garde(); S = segments(); par = defaultdict(list); t0 = time.time(); RES.mkdir(parents=True, exist_ok=True)
    split = json.loads((LOTS / "split.json").read_text())["files"]
    O = {s["id"]: s["class"] for s in json.loads((ROOT / "data/annotation/review-750/manifest-review-750.json").read_text())["segments"] if split.get(s["file"]) == "train"}
    for s in S:
        par[s["file"]].append(s)
    L, pannes = {}, Counter(); ctx = mp.get_context("spawn")
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        for i, q in enumerate([pool.submit(analyse, j) for j in sorted(par.items())]):
            try:
                L.update(q.result())
            except Exception as e:
                pannes[type(e).__name__] += 1
            etape(f"fichiers {i + 1} sur {len(par)} pannes {sum(pannes.values())}")
    assert not pannes, dict(pannes)
    out = {"fichiers": n, "segments": len(S), "minutes_analyse": round((time.time() - t0) / 60, 1)}
    save = lambda: (RES / "stations.json").write_text(json.dumps(out, ensure_ascii=False, indent=1)); save()
    noms = sorted({s["station"] for s in S}); lettre = {q: chr(65 + i) for i, q in enumerate(noms)}
    G = {"fichier": plis(S), "station": {s["file"]: s["station"] for s in S}, "jour": {s["file"]: jour(s["file"]) for s in S}}
    (W / "donnees.pkl").write_bytes(pickle.dumps((S, L, G, O))); R = defaultdict(dict)
    jobs = [(nom, c) for nom, q in REGLAGES.items() for c in sorted(set(G[q[0]].values()))]
    with ProcessPoolExecutor(COEURS, mp_context=ctx) as pool:
        for i, (nom, p) in enumerate(pool.map(pli, jobs)):
            R[nom].update(p); etape(f"plis {i + 1} sur {len(jobs)}")
    R["ina brut, aucun apprentissage"] = {i: [x["ina"], False, 0.0] for i, x in L.items()}
    out["reglages"] = {nom: bilan(S, r, O, lettre) for nom, r in R.items()}
    med = lambda l: round(float(np.median(l)), 3); out["signal_par_station"] = {lettre[q]: {k: med([L[s["id"]]["signal"][k] for s in S if s["station"] == q and s["class"] != "silence"]) for k in ("db", "crete_db", "grave", "aigu_4k", "hz95", "hz99")} for q in noms}
    priv = Path(os.environ["PRIVE_DIR"]); priv.mkdir(parents=True, exist_ok=True)
    (priv / "modele-stations.json").write_text(json.dumps({"lettres": lettre, "extraits": [{k: s[k] for k in ("id", "file", "station", "start_ms", "end_ms", "class", "overlap_music_speech", "extra")} | {"origine": O.get(s["id"]), "signal": L[s["id"]]["signal"], "ina": L[s["id"]]["ina"], "predit": {nom: r[s["id"]] for nom, r in R.items()}} for s in S], "reglages": list(R)}, ensure_ascii=False, separators=(",", ":")))
    out["termine"] = True; save()


if __name__ == "__main__":
    main()
