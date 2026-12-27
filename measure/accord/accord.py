"""Erreur commune du modèle et d'inaSpeechSegmenter, entraînement seul, validation croisée par fichier.

Audio traité comme neuf ; règle de blocs appliquée aux deux sorties ; vérité = extraits annotés.
Temps d'antenne par pas de 100 ms, sur les extraits annotés Parole ou Musique (ISC-11).
Règle de lecture, fixée avant le run, sur les extraits du banc (sans les ajouts) : la proposition
d'échantillonnage stratifié « tient » si l'erreur commune (accord des deux et tous deux faux) est
d'au plus 4 %, et si la demi-largeur prévue de l'écart entre stations est d'au plus 10 points
pour chacune des 6 stations avec 50 extraits jugés par station. Chiffres agrégés seulement."""
import random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blocs"))
from blocs import *  # même analyse et mêmes plis que la mesure des blocs

PAS_MS, DEUX = 100, ("parole", "musique")
PART_DESACCORD = 0.36  # part des extraits jugés tirée dans les désaccords
Z = 2.64  # 95 % corrigé pour 6 stations


def pas(spans, debut, fin):
    i, out = 0, []
    for t in range(debut + PAS_MS // 2, fin, PAS_MS):
        while i < len(spans) and t >= spans[i][1]:
            i += 1
        out.append(spans[i][2] if i < len(spans) and spans[i][0] <= t else None)
    return out


def compter(S, modele, ina):
    """Par fichier : pas d'accord, accords faux, pas de désaccord, désaccords où le modèle a tort."""
    par = defaultdict(Counter)
    for s in S:
        if s["class"] not in DEUX:
            continue
        f, q = s["file"], (s["start_ms"], s["end_ms"])
        for m, n in zip(pas(modele[f], *q), pas(ina[f], *q)):
            if m is None or n is None:
                continue
            c = par[(s["station"], f)]
            if m == n:
                c["accord"] += 1; c["accord_faux"] += m != s["class"]
            else:
                c["desaccord"] += 1; c["desaccord_modele_faux"] += m != s["class"]
                c["desaccord_ina_faux"] += n != s["class"]
    return par


def somme(cs):
    t = Counter()
    for c in cs:
        t.update(c)
    return t


def taux(t):
    a, d = t["accord"], t["desaccord"]
    e = t["accord_faux"] / a if a else None
    q = t["desaccord_modele_faux"] / d if d else None
    return {"secondes": round((a + d) * PAS_MS / 1000), "part_desaccord": d / (a + d) if a + d else None,
            "erreur_commune": e, "erreur_modele_dans_les_desaccords": q,
            "erreur_ina_dans_les_desaccords": t["desaccord_ina_faux"] / d if d else None,
            "erreur_modele": (t["accord_faux"] + t["desaccord_modele_faux"]) / (a + d) if a + d else None}


def variance(t, n):
    """Variance de l'erreur d'une station estimée sur n extraits jugés, taux nuls lissés."""
    a, d = t["accord"], t["desaccord"]
    part = d / (a + d)
    e = (t["accord_faux"] + 0.5) / (a / 50 + 1) if not t["accord_faux"] else t["accord_faux"] / a
    q = min(max(t["desaccord_modele_faux"] / d if d else 0.5, 0.1), 0.9)
    nd = round(n * PART_DESACCORD)
    return part**2 * q * (1 - q) / nd + (1 - part) ** 2 * e * (1 - e) / (n - nd)


def intervalle_fichiers(cs, cle_num, cle_den, graine=20261102):
    rng, v = random.Random(graine), []
    for _ in range(2000):
        t = somme(rng.choices(cs, k=len(cs)))
        if t[cle_den]:
            v.append(t[cle_num] / t[cle_den])
    v.sort()
    return [v[int(0.025 * len(v))], v[int(0.975 * len(v))]] if v else None


def bilan_accord(S, modele, ina):
    par = compter(S, modele, ina)
    stations = sorted({k[0] for k in par})
    tot = {st: somme(c for k, c in par.items() if k[0] == st) for st in stations}
    largeurs = {}
    for n in (50, 60, 100):
        v = {st: variance(tot[st], n) for st in stations}
        largeurs[str(n)] = {chr(65 + i): round(100 * Z * (v[st] + sum(v[o] for o in stations if o != st) / max(1, len(stations) - 1) ** 2) ** 0.5, 1)
                            for i, st in enumerate(stations)}
    ensemble = taux(somme(par.values()))
    ensemble["erreur_commune_ic95"] = intervalle_fichiers(list(par.values()), "accord_faux", "accord")
    return {"ensemble": ensemble, "par_station": {chr(65 + i): taux(tot[st]) for i, st in enumerate(stations)},
            "demi_largeur_points_par_extraits_juges": largeurs,
            "tient": bool(len(stations) == 6 and ensemble["erreur_commune"] is not None
                          and ensemble["erreur_commune"] <= 0.04 and max(largeurs["50"].values()) <= 10)}


def calcul():
    n = garde(); S = segments(); par = defaultdict(list); RES.mkdir(parents=True, exist_ok=True)
    for s in S:
        par[s["file"]].append(s)
    L = {v: {} for v in VUES}; pannes = Counter()
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        for i, q in enumerate([pool.submit(un, (f, q)) for f, q in sorted(par.items())]):
            try:
                _, l, _, _ = q.result()
                for v in VUES:
                    L[v].update({x["id"]: x for x in l[v]})
            except Exception as e:
                pannes[type(e).__name__] += 1
            etape(f"fichiers {i + 1} sur {len(par)} pannes {sum(pannes.values())}")
    assert not pannes, dict(pannes)
    P = plis(S); (W / "donnees.pkl").write_bytes(pickle.dumps((S, L, P))); spans = {}
    with ProcessPoolExecutor(COEURS, mp_context=mp.get_context("spawn")) as pool:
        for i, (k, o) in enumerate(pool.map(pli, range(K))):
            spans.update(o["neuf"]); etape(f"plis {i + 1} sur {K}")
    bloc = lambda rows: [(b.start_ms, b.end_ms, b.label.value)
                         for b in build_blocks([Piece(a, b, ClassLabel(c)) for a, b, c in rows], 0)[0]]
    modele, ina = {}, {}
    for f in par:
        a = pickle.loads((W / f"neuf-{cle(f)}.pkl").read_bytes())
        modele[f] = bloc(spans[f])
        ina[f] = bloc([(x.start_ms, x.end_ms, x.label.value) for x in a.ina_layer if x.end_ms > x.start_ms])
    out = {"fichiers": n, "banc": bilan_accord([s for s in S if not s["extra"]], modele, ina),
           "banc_et_ajouts": bilan_accord(S, modele, ina), "termine": True}
    (RES / "accord.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    calcul()
