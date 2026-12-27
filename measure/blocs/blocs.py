"""Seuil d'absorption des blocs, choisi sur l'entraînement seul (validation croisée par fichier).

Règle de choix, fixée avant lecture : audio traité comme neuf ; extraits Parole et Musique annotés
de plus de 8 s (leur vérité ne dépend pas du seuil) ; le plus petit seuil à moins de 0,1 point du meilleur.
Sortie : chiffres agrégés seulement."""
import random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "livre"))
from livre import *
from antenly_api.annotation.models import ClassLabel
from antenly_api.segmentation.blocks import ABSORB_CAP_MS, Piece, build_blocks

SEUILS = list(range(0, ABSORB_CAP_MS + 1, 500))
DEUX = ("parole", "musique")
PAS = 100
LOTS_DUREE = {"plus_de_8_s": lambda d: d > 8000, "tous": lambda d: True, "8_s_ou_moins": lambda d: d <= 8000}


def pli(k):
    """Un pli : apprend sur les autres fichiers, puis segmente en entier les fichiers du pli."""
    S, L, P = pickle.loads((W / "donnees.pkl").read_bytes())
    tr = [s for s in S if P[s["file"]] != k]; va = [s for s in S if P[s["file"]] == k]
    assert not {s["file"] for s in tr} & {s["file"] for s in va}
    it = [item(s, L[v][s["id"]], True, None) for s in tr for v in VUES]
    art = classifier._build_artifact(it, seed=SEED, fit=classifier._fit_models(it, station_names=sorted({s["station"] for s in tr}), seed=SEED))
    out = {v: {} for v in VUES}
    for v in VUES:
        for f in sorted({s["file"] for s in va}):
            a = pickle.loads((W / f"{v}-{cle(f)}.pkl").read_bytes()); st = next(s["station"] for s in va if s["file"] == f)
            out[v][f] = [(b.start_ms, b.end_ms, b.label.value) for b in classifier.classify_spans(a, art, station=st)]
    return k, out


def justes(blocs, s):
    """Pas de 100 ms de l'extrait dont le bloc porte la classe annotée."""
    n = ok = i = 0
    for t in range(s["start_ms"] + PAS // 2, s["end_ms"], PAS):
        while i < len(blocs) and t >= blocs[i].end_ms:
            i += 1
        if i == len(blocs):
            break
        n += 1; ok += blocs[i].label.value == s["class"]
    return ok, n


def pct(ok, n):
    return round(100 * ok / n, 2) if n else None


def bilan(S, spans):
    """Pour chaque seuil : justesse par lot de durée, et ce que la règle absorbe sur les fichiers entiers."""
    fichiers = sorted(spans); par_seuil, detail = {}, {}
    D = [s for s in S if s["class"] in DEUX and s["file"] in spans]
    heures = sum(l[-1][1] - l[0][0] for l in spans.values() if l) / 3.6e6
    for t in SEUILS:
        B = {f: build_blocks([Piece(a, b, ClassLabel(c)) for a, b, c in spans[f]], t) for f in fichiers}
        note = {s["id"]: justes(B[s["file"]][0], s) for s in D}
        detail[t] = note
        r = {}
        for extra, nom_extra in ((False, "banc"), (True, "banc_et_ajouts")):
            for lot, garde_lot in LOTS_DUREE.items():
                q = [note[s["id"]] for s in D if (extra or not s["extra"]) and garde_lot(s["end_ms"] - s["start_ms"])]
                r[f"{nom_extra}, {lot}"] = {"pct": pct(sum(x for x, _ in q), sum(n for _, n in q)), "extraits": len(q), "secondes": round(sum(n for _, n in q) * PAS / 1000)}
        ev = [e for f in fichiers for e in B[f][1] if e.label.value in DEUX]
        r["blocs_par_heure"] = round(sum(len(B[f][0]) for f in fichiers) / heures, 1)
        r["passages_parole_ou_musique_absorbes"] = len(ev)
        r["part_antenne_absorbee_pct"] = round(100 * sum(e.end_ms - e.start_ms for e in ev) / (heures * 3.6e6), 2)
        par_seuil[t] = r
    return par_seuil, detail


def choisir(par_seuil):
    note = {t: r["banc, plus_de_8_s"]["pct"] for t, r in par_seuil.items()}
    return min(t for t in note if note[t] >= max(note.values()) - 0.1)


def gain_ic(S, detail, t, graine=SEED):
    """Gain du seuil t sur 0, extraits de plus de 8 s du banc ; tirage des fichiers."""
    par = defaultdict(lambda: [0, 0, 0])
    for s in S:
        if s["id"] in detail[t] and not s["extra"] and s["end_ms"] - s["start_ms"] > 8000:
            x = par[s["file"]]; x[0] += detail[t][s["id"]][0]; x[1] += detail[0][s["id"]][0]; x[2] += detail[t][s["id"]][1]
    v = list(par.values()); rng = random.Random(graine); d = []
    for _ in range(2000):
        q = rng.choices(v, k=len(v)); d.append(100 * sum(a - b for a, b, _ in q) / sum(n for *_, n in q))
    d.sort()
    return {"points": round(100 * sum(a - b for a, b, _ in v) / sum(n for *_, n in v), 2), "ic95": [round(d[50], 2), round(d[1949], 2)], "fichiers": len(v)}


def main():
    n = garde(); S = segments(); par = defaultdict(list); t0 = time.time(); RES.mkdir(parents=True, exist_ok=True)
    for s in S:
        par[s["file"]].append(s)
    L = {v: {} for v in VUES}; pannes = Counter()
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        fu = [pool.submit(un, (f, q)) for f, q in sorted(par.items())]
        for i, q in enumerate(fu):
            try:
                _, l, _, _ = q.result()
                for v in VUES:
                    L[v].update({x["id"]: x for x in l[v]})
            except Exception as e:
                pannes[type(e).__name__] += 1
            etape(f"fichiers {i + 1} sur {len(fu)} pannes {sum(pannes.values())}")
    assert not pannes, dict(pannes)
    out = {"fichiers": n, "segments": len(S), "minutes_analyse": round((time.time() - t0) / 60, 1)}
    P = plis(S); (W / "donnees.pkl").write_bytes(pickle.dumps((S, L, P))); spans = {v: {} for v in VUES}
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        for i, (k, o) in enumerate(pool.map(pli, range(K))):
            for v in VUES:
                spans[v].update(o[v])
            etape(f"plis {i + 1} sur {K}")
    for v in VUES:
        par_seuil, detail = bilan(S, spans[v])
        out[v] = {"seuils_ms": {str(t): r for t, r in par_seuil.items()}, "choix_ms": choisir(par_seuil)}
        out[v]["gain_du_choix"] = gain_ic(S, detail, out[v]["choix_ms"])
    out["choix_retenu_ms"] = out["neuf"]["choix_ms"]; out["termine"] = True
    (RES / "blocs.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
