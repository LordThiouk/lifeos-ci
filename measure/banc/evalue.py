"""Étape 3 : validation croisée sur l'entraînement seul, réglages choisis dans les plis. Chiffres agrégés seulement."""
import json, math, sys, time, warnings
from collections import Counter, defaultdict
import numpy as np
from joblib import Parallel, delayed
from commun import *
warnings.filterwarnings("ignore")
from sklearn.decomposition import PCA
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import recall_score
from sklearn.model_selection import GroupKFold
from sklearn.preprocessing import StandardScaler

S = segments(); PLI = plis(S); N = len(S)
REF = json.loads((W / "ref.json").read_text())
B = np.load(W / "base.npz"); assert list(B["ids"]) == [s["id"] for s in S]
STN = sorted({s["station"] for s in S})
F = {"a": B["a"], "x": B["x"], "st": np.array([[s["station"] == q for q in STN] for s in S], float)}


def heure(s):  # heure de diffusion lue dans l'horodatage du fichier
    z = cle(s["file"]).split("_")[-1][:15]
    h = int(z[9:11]) + int(z[11:13]) / 60 + s["start_ms"] / 3.6e6
    return [math.sin(2 * math.pi * h / 24), math.cos(2 * math.pi * h / 24), math.sin(4 * math.pi * h / 24), math.cos(4 * math.pi * h / 24)]


F["h"] = np.array([heure(s) for s in S])
MOD = []
for m in ("yamnet", "panns", "mn10", "ast", "clap", "whisper", "ecapa"):
    try:
        z = [np.load(W / f"emb/{m}/{s['id']}.npz") for s in S]
        F[m] = np.stack([q["s"] for q in z])
        if m == "yamnet":
            F[m + "_c"] = np.stack([q["c"] for q in z])
        if m in ("whisper", "ecapa"):
            F[m + "_c"] = np.stack([q["c"] if "c" in q.files else np.zeros_like(z[0]["s"]) for q in z])
        MOD.append(m)
    except (FileNotFoundError, KeyError) as e:
        print("absent", m, type(e).__name__)
fich = np.array([s["file"] for s in S]); pli = np.array([PLI[f] for f in fich]); extra = np.array([s["extra"] for s in S])
Yc = np.array([s["class"] for s in S], object)
Ye = np.array([s["emission_type"] if s["class"] == "parole" and s["emission_type"] else None for s in S], object)
C_GRILLE = (0.001, 0.01, 0.1, 1.0)


def prep(blocs, tr):
    """Chaque bloc : centré-réduit puis réduit à 96 axes au plus, ajusté sur l'apprentissage seulement."""
    out = []
    for b in blocs:
        sc = StandardScaler().fit(F[b][tr]); z = sc.transform(F[b])
        z = np.clip(z, -8, 8)
        if z.shape[1] > 120:
            p = PCA(min(96, len(tr) - 1), random_state=0).fit(z[tr]); z = p.transform(z) / np.sqrt(p.explained_variance_[0]) * 3
        out.append(z)
    return np.hstack(out)


def ajuste(z, y, tr, c, w):
    return LogisticRegression(C=c, max_iter=1500, class_weight=w).fit(z[tr], y[tr])


def note(y, p, cible):
    ok = np.mean(p == y)
    pres = [k for k in cible if (y == k).sum() >= 3]
    return ok + recall_score(list(y), list(p), labels=pres, average="macro", zero_division=0)


def probas(blocs, y, tr, va, classes, cible):
    """Probabilités de va ; C et pondération choisis par validation interne groupée par fichier."""
    best = (-1, None, None)
    plis_i = list(GroupKFold(min(3, len(set(fich[tr])))).split(tr, groups=fich[tr]))
    Z = [prep(blocs, tr[a]) for a, _ in plis_i]
    ev = ~extra[tr] & np.isin(list(y[tr]), cible)
    for c in C_GRILLE:
        for w in (None, "balanced"):
            p = np.empty(len(tr), object)
            for z, (a, b) in zip(Z, plis_i):
                p[b] = ajuste(z, y, tr[a], c, w).predict(z[tr[b]])
            best = max(best, (note(y[tr][ev], p[ev], cible), c, w), key=lambda t: t[0])
    z = prep(blocs, tr); m = ajuste(z, y, tr, best[1], best[2])
    out = np.full((len(va), len(classes)), 1e-6)
    q = m.predict_proba(z[va])
    for j, k in enumerate(m.classes_):
        out[:, classes.index(k)] = q[:, j]
    return out


def cv(blocs, y, avec_extra=True, cible=PRD):
    ok = np.array([v is not None for v in y])
    classes = sorted({v for v in y if v is not None})
    P = np.full((N, len(classes)), np.nan)
    for k in range(K):
        tr = np.where(ok & (pli != k) & (avec_extra | ~extra))[0]; va = np.where(ok & (pli == k))[0]
        if len(va):
            P[va] = probas(blocs, y, tr, va, classes, cible)
    return P, classes


def wilson(k, n, z=1.96):
    if not n:
        return None
    p, d = k / n, 1 + z * z / n
    m, h = (p + z * z / (2 * n)) / d, z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return [round(100 * (m - h), 1), round(100 * (m + h), 1)]


def tx(ok):
    ok = np.asarray(ok, bool)
    return [int(ok.sum()), len(ok), round(100 * float(ok.mean()), 1) if len(ok) else None, wilson(int(ok.sum()), len(ok))]


def score(pred, masque):
    ok = pred == Yc
    r = {"global": tx(ok[masque]), "rappel": {c: tx(ok[masque & (Yc == c)]) for c in PRD}}
    r["precision"] = {c: [int((ok & masque & (pred == c)).sum()), int((masque & (pred == c)).sum())] for c in PRD}
    e = {}
    for q in STN:
        m = masque & np.array([s["station"] == q for s in S])
        e[q] = tx(~ok[m])[:3]
    r["erreur_station"] = e
    v = [a[2] for a in e.values() if a[1]]
    r["ecart_stations_pts"] = round(max(v) - min(v), 1)
    return r


prdm = np.isin(list(Yc), PRD); off, elarg = prdm & ~extra, prdm
out = {"modeles": {}, "effectifs": {"officiel": int(off.sum()), "elargi": int(elarg.sum()), "classes": dict(Counter(Yc[off])), "classes_elargi": dict(Counter(Yc[elarg]))}, "calage": json.loads((W / "calage.json").read_text())}
for m in MOD:
    p = W / f"info-{m}.json"
    out["modeles"][m] = json.loads(p.read_text()) if p.exists() else {}


def save():
    blob = json.dumps(out, ensure_ascii=False, indent=1)
    assert not any(s["id"] in blob or cle(s["file"]) in blob for s in S)
    (RES / "banc.json").write_text(blob)


save()
# 1. calage audio / étiquettes, sans apprentissage
D = [-60, -30, -15, -10, -7, -5, -3, -2, -1, -0.5, 0, 0.5, 1, 2, 3, 5, 7, 10, 15, 30, 60]
T = {f: np.load(W / f"trame/{cle(f)}.npy") for f in set(fich) if (W / f"trame/{cle(f)}.npy").exists()}
if T:
    def bon(s, d):
        t = T[s["file"]]; a, b = (s["start_ms"] / 1000 + d) / 0.48, (s["end_ms"] / 1000 + d) / 0.48
        q = t[max(0, int(a)): max(int(a) + 1, int(b))]
        return None if a < 0 or not len(q) else ("parole" if q[:, 0].mean() > q[:, 1].mean() else "musique") == s["class"]
    cal = {}
    for nom, g in (("officiel", lambda s: not s["extra"]), ("ajoutes", lambda s: s["extra"])):
        L = [s for s in S if s["class"] in ("parole", "musique") and g(s)]
        cal[nom] = {str(d): round(100 * float(np.mean([v for s in L if (v := bon(s, d)) is not None])), 1) for d in D}
        cal[nom + "_n"] = len(L)
        cal[nom + "_station"] = {q: {str(d): round(100 * float(np.mean([v for s in L if s["station"] == q and (v := bon(s, d)) is not None] or [0])), 1) for d in (-10, -5, -2, 0, 2, 5, 10)} for q in STN}
        # selon la position dans le fichier : une dérive ferait baisser le taux en fin de fichier
        pos = [(s["start_ms"] / 1000 / (len(T[s["file"]]) * 0.48), bon(s, 0)) for s in L]
        cal[nom + "_position"] = {f"{int(a*100)}-{int(a*100)+25}%": tx([v for p, v in pos if v is not None and a <= p < a + 0.25])[:3] for a in (0, 0.25, 0.5, 0.75)}
    cal["niveau_db_median"] = {c: round(float(np.median(B["x"][Yc == c, 2])), 1) for c in CLASSES if (Yc == c).any()}
    cal["origine"] = {f"{a}->{b}": n for (a, b), n in Counter((s["source_class"], s["class"]) for s in S if not s["extra"]).most_common(20)}
    par = defaultdict(list)
    for s in S:
        if s["class"] in ("parole", "musique") and not s["extra"]:
            par["pré-annotation gardée" if s["source_class"] == s["class"] else "pré-annotation corrigée"].append(bon(s, 0))
    cal["accord_yamnet_selon_correction"] = {k: tx([v for v in q if v is not None])[:3] for k, q in par.items()}
    out["calage"]["decalage_s_vers_accord_pct"] = cal
    save()
# 2. classe du segment
ref = np.array([REF.get(s["id"]) for s in S], object)
out["classe"] = {"0 modèle actuel": score(ref, off)}
save()
V = {"a+st": ["a", "st"], "x+st": ["x", "st"]}
for m in MOD:
    V[m] = [m]; V[m + "+x"] = [m, "x"]
    V[m + "+a+x+st"] = [m, "a", "x", "st"]
for m in ("yamnet",):
    if m in MOD:
        V[m + "+contexte60+x"] = [m, m + "_c", "x"]
if os.environ.get("LISTE"):  # liste seule : votes des briques isolées
    V = {m: [m] for m in MOD}
t = time.time()
res = Parallel(4)(delayed(cv)(b, Yc) for b in V.values())
print("classe", round(time.time() - t))
P = {n: r[0] for n, r in zip(V, res)}; CL = res[0][1]


def pred(p, cl=CL):
    q = np.empty(N, object); b = ~np.isnan(p[:, 0])
    q[b] = [cl[i] for i in p[b].argmax(1)]
    return q


if os.environ.get("LISTE"):
    votes = np.stack([pred(P[m]) for m in MOD], 1)
    un = np.array([len(set(v)) == 1 for v in votes])
    fx = np.where(un & (votes[:, 0] != Yc) & off)[0]
    rng = np.random.default_rng(SEED)
    ok = np.where(un & (votes[:, 0] == Yc) & off & np.isin(list(Yc), ("parole", "musique")))[0]
    tem = []  # témoins non contestés, même répartition par station
    for q, n in Counter(S[i]["station"] for i in fx).items():
        c = [i for i in ok if S[i]["station"] == q]
        tem += list(rng.permutation(c)[: math.ceil(n / 2)])
    ids = lambda L: sorted(S[i]["id"] for i in L)
    from pathlib import Path
    Path(os.environ["PRIVE_DIR"], "liste.json").write_text(json.dumps({"contestes": ids(fx), "temoins": ids(tem)}))
    (RES / "liste-chiffres.json").write_text(json.dumps({"briques": MOD, "contestes": len(fx), "temoins": len(tem), "termine": True,
        "detail": {f"{a} -> {b}": n for (a, b), n in Counter(zip(Yc[fx], votes[fx, 0])).most_common(12)}}, ensure_ascii=False))
    sys.exit(0)


def ajoute(nom, p, bloc="classe"):
    q = pred(p); r = score(q, off); r["elargi"] = {k: v for k, v in score(q, elarg).items() if k in ("global", "rappel", "ecart_stations_pts")}
    a, b = (q == Yc)[off], (ref == Yc)[off]
    r["contre_actuel"] = {"gagnes": int((a & ~b).sum()), "perdus": int((~a & b).sum())}
    out[bloc][nom] = r


for n, p in P.items():
    ajoute(n, p)
save()
mix = lambda L: np.mean([np.log(P[n]) for n in L], 0)
pp = [m + "+a+x+st" for m in MOD if m != "ecapa"]; perm = [n for n in pp if not n.startswith("panns")]
FUS = {"fusion sans PANNs": perm, "fusion avec PANNs": pp, "fusion yamnet+ast+whisper": [n for n in perm if n.split("+")[0] in ("yamnet", "ast", "whisper")],
       "fusion yamnet+clap": [n for n in perm if n.split("+")[0] in ("yamnet", "clap")]}
for n, L in FUS.items():
    if L:
        P[n] = mix(L); ajoute(n, P[n])
save()
best = P["fusion sans PANNs"]; q = np.exp(best); q /= q.sum(1, keepdims=True); pr = pred(best)
conf = np.nanmax(q, 1)
out["confusion_fusion"] = {c: dict(Counter(pr[off & (Yc == c)]).most_common()) for c in PRD}
# tri par confiance : part traitée seule quand on garde les plus sûrs
o = np.where(off)[0]; o = o[np.argsort(-conf[o])]; ok = (pr == Yc)[o]
cum = np.cumsum(ok) / np.arange(1, len(ok) + 1)
out["tri_par_confiance"] = {f"couverture {c}%": round(100 * float(cum[int(len(ok) * c / 100) - 1]), 1) for c in (30, 40, 50, 60, 70, 80, 90, 100)}
for cible in (0.9, 0.95):
    w = np.where(cum >= cible)[0]
    out["tri_par_confiance"][f"couverture à {int(cible*100)}%"] = round(100 * float(w[-1] + 1) / len(ok), 1) if len(w) else 0
# erreurs unanimes : toutes les briques disent la même autre classe
votes = np.stack([pred(P[m]) for m in MOD if m != "ecapa"], 1)
un = np.array([len(set(v)) == 1 for v in votes])
fx = un & (votes[:, 0] != Yc) & off
out["desaccord_unanime"] = {"segments": int(fx.sum()), "sur_erreurs_fusion": int(((pr != Yc) & off).sum()), "detail": {f"{a} -> {b}": n for (a, b), n in Counter(zip(Yc[fx], votes[fx, 0])).most_common(12)},
                            "duree_mediane_s": round(float(np.median(np.exp(B["x"][fx, 0]))), 1) if fx.any() else None, "accord_unanime_juste": int((un & (votes[:, 0] == Yc) & off).sum())}
dur = np.exp(B["x"][:, 0]); okf = pr == Yc
out["exactitude_par_duree"] = {f"{a}-{b}s": tx(okf[off & (dur >= a) & (dur < b)])[:3] for a, b in ((0, 3), (3, 8), (8, 20), (20, 31))}
save()
# 3. courbe d'apprentissage : plus d'étiquettes aideraient-elles ?
base = (perm or pp)[-1].split("+")[0]; bl = V[(("ast" if "ast" in MOD else base) + "+a+x+st")]


def partiel(frac, g):
    rng = np.random.default_rng(g); r = np.full((N, len(CL)), np.nan)
    for k in range(K):
        tr = np.where(pli != k)[0]; fs = sorted(set(fich[tr])); garde_ = set(rng.permutation(fs)[: max(3, int(frac * len(fs)))])
        tr = np.array([i for i in tr if fich[i] in garde_]); va = np.where(pli == k)[0]
        r[va] = probas(bl, Yc, tr, va, CL, PRD)
    p = pred(r); s = score(p, off)
    return s["global"][2], np.mean([s["rappel"][c][2] for c in PRD if s["rappel"][c][2] is not None])


cour = Parallel(4)(delayed(partiel)(f, g) for f in (0.25, 0.5, 0.75) for g in range(4))
out["courbe_apprentissage"] = {f"{int(100*f)}% des fichiers": [round(float(np.mean([cour[4 * i + g][j] for g in range(4)])), 1) for j in (0, 1)] for i, f in enumerate((0.25, 0.5, 0.75))}
save()
# 4. type d'émission des segments parlés
em = np.array([v is not None for v in Ye]); eo = em & ~extra
TYPES = sorted({v for v in Ye[em]}); CIB = [t for t in TYPES if (Ye[eo] == t).sum() >= 3]


def regle():
    r = np.empty(N, object)
    for k in range(K):
        by, tot = defaultdict(Counter), Counter()
        for i in np.where(em & (pli != k))[0]:
            by[S[i]["station"]][Ye[i]] += 1; tot[Ye[i]] += 1
        for i in np.where(em & (pli == k))[0]:
            d = by[S[i]["station"]]
            r[i] = (d or tot).most_common(1)[0][0]
    return r


def se(q):
    ok = q == Ye
    r = {"global": tx(ok[eo]), "rappel": {t: tx(ok[eo & (Ye == t)])[:3] for t in TYPES if (Ye[eo] == t).any()}, "elargi": tx(ok[em])}
    v = [tx(ok[eo & np.array([s["station"] == z for s in S])])[2] for z in STN if (eo & np.array([s["station"] == z for s in S])).any()]
    r["ecart_stations_pts"] = round(max(v) - min(v), 1)
    return r


out["emission"] = {"0 type majoritaire de la station": se(regle())}
E = {"heure+station": ["h", "st"]}
for m in MOD:
    E[m] = [m]
    c = [m] + ([m + "_c"] if m + "_c" in F else [])
    if len(c) > 1:
        E[m + "+contexte60"] = c
    E[m + "+contexte60+station" if len(c) > 1 else m + "+station"] = c + ["st"]
    E[m + "+contexte60+heure+station" if len(c) > 1 else m + "+heure+station"] = c + ["h", "st"]
if {"whisper", "ecapa"} <= set(MOD):
    E["whisper+ecapa+contexte60+station"] = ["whisper", "whisper_c", "ecapa", "ecapa_c", "st"]
re_ = Parallel(4)(delayed(cv)(b, Ye, True, CIB) for b in E.values())
PE = {n: r[0] for n, r in zip(E, re_)}; CE = re_[0][1]
for n, p in PE.items():
    out["emission"][n] = se(pred(p, CE))
for n, L in {"fusion son+station": [k for k in PE if k.endswith("+station") and "heure" not in k], "fusion son+heure+station": [k for k in PE if k.endswith("heure+station")]}.items():
    out["emission"][n] = se(pred(np.mean([np.log(PE[k]) for k in L], 0), CE))
b = max((k for k in out["emission"]), key=lambda k: out["emission"][k]["global"][2])
q = regle() if b.startswith("0 ") else None
# deux types seulement (débat contre journal) : la frontière est-elle apprenable ?
Y2 = np.array([v if v in ("debat", "journal") else None for v in Ye], object); m2 = np.array([v is not None for v in Y2]) & ~extra
d2 = {}
for n in ("whisper", "ecapa", "yamnet", "clap"):
    if n in MOD:
        p2, c2 = cv([n] + ([n + "_c"] if n + "_c" in F else []) + ["st"], Y2, True, ["debat", "journal"])
        d2[n] = tx((pred(p2, c2) == Y2)[m2])
out["debat_contre_journal"] = {"majoritaire": tx(np.array(Y2[m2] == "debat")), **d2}
# homogénéité : un fichier contient-il un seul type ?
hom = [Counter(Ye[(fich == f) & em]).most_common(1)[0][1] / ((fich == f) & em).sum() for f in set(fich[em])]
out["emission_homogeneite_fichier_pct"] = round(100 * float(np.mean(hom)), 1)
# 5. drapeau voix sur musique : fausses alertes au seuil qui garde le rappel demandé
Yo = np.array([None if type(s["overlap_music_speech"]) is not bool else ("oui" if s["overlap_music_speech"] else "non") for s in S], object)
oo = np.array([v is not None for v in Yo]) & ~extra
if (Yo[oo] == "oui").sum() >= 10:
    from sklearn.metrics import roc_auc_score
    O = {"actuel (traits)": ["a", "st"]}
    for m in MOD:
        O[m] = [m]; O[m + "+a+st"] = [m, "a", "st"]
    ro = Parallel(4)(delayed(cv)(b, Yo, True, ["oui", "non"]) for b in O.values())
    PO = {n: r[0][:, r[1].index("oui")] for n, r in zip(O, ro)}
    PO["fusion"] = np.mean([PO[n] for n in PO if n.endswith("+a+st")], 0)
    vrai = Yo[oo] == "oui"; bl = {"vrais": int(vrai.sum()), "faux": int((~vrai).sum())}
    for n, p in PO.items():
        q = p[oo]; d = {"aire_sous_courbe": round(float(roc_auc_score(vrai, q)), 3)}
        for c in (0.85, 0.95):
            seuil = np.sort(q[vrai])[::-1][math.ceil(c * vrai.sum()) - 1]; lev = q >= seuil
            d[f"rappel {int(c * 100)}%"] = {"rappel": tx(lev[vrai]), "fausses_alertes": tx(lev[~vrai]), "precision": tx(vrai[lev])}
        bl[n] = d
    out["superposition"] = bl
out["termine"] = True
save()
