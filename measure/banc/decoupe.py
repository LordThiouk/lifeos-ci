"""Étape 1 (environnement du projet) : modèle actuel, calage des fichiers, extraits audio autour des segments."""
import json, math, subprocess, sys, time
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from commun import *
sys.path.insert(0, str(ROOT / "api/src"))
CTX = 60.0


def pcm(path, sr):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-i", path, "-ac", "1", "-ar", str(sr), "-f", "s16le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<i2")


def calage(path, n16):
    """Horodatage du conteneur contre nombre d'échantillons décodés."""
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "packet=pts_time,duration_time", "-of", "csv=p=0", path], capture_output=True, text=True).stdout
    pt = np.array([[float(x) for x in l.split(",")[:2]] for l in r.splitlines() if l.count(",") >= 1 and "N/A" not in l])
    fin = pt[:, 0] + pt[:, 1]
    trous = pt[1:, 0] - fin[:-1]
    return {"debut": float(pt[0, 0]), "duree_horodatee": float(fin[-1] - pt[0, 0]), "duree_decodee": n16 / 16000, "trous": int((trous > 0.1).sum()), "trous_s": float(trous[trous > 0.1].sum()), "retours": int((trous < -0.1).sum())}


def un(job):
    f, segs = job
    from antenly_api.segmentation import segmenter
    path = CORPUS / f
    a = segmenter.analyse_file(path, with_repetitions=False, file_name=f)
    assert a.from_timeline
    fa = np.array([a.classification_features(s["start_ms"], s["end_ms"]) for s in segs], np.float32)
    p16, p32 = pcm(path, 16000), pcm(path, 32000)
    rms = 20 * math.log10(max(1e-9, float(np.sqrt(np.mean(np.square(p16.astype(np.float32) / 32768, dtype=np.float64))))))
    x = []
    for s in segs:
        c = p16[int(s["start_ms"] * 16): int(s["end_ms"] * 16)].astype(np.float32) / 32768
        db = 20 * math.log10(max(1e-6, float(np.sqrt(np.mean(c ** 2))) if len(c) else 1e-6))
        x.append([math.log(max(0.1, (s["end_ms"] - s["start_ms"]) / 1000)), db, db - rms])
        for p, k, m in ((p16, 16, CTX), (p32, 32, 0.0)):  # 16 kHz avec contexte, 32 kHz segment seul
            deb = max(0, int((s["start_ms"] - m * 1000) * k))
            np.save(W / f"clips/{s['id']}.{k}.npy", p[deb: int((s["end_ms"] + m * 1000) * k)])
        (W / f"clips/{s['id']}.json").write_text(json.dumps({"avant": s["start_ms"] / 1000 - max(0, int((s["start_ms"] - CTX * 1000) * 16)) / 16000}))
    np.savez(W / f"feat/{cle(f)}.npz", ids=[s["id"] for s in segs], a=fa, x=np.array(x, np.float32), rms=rms)
    return f, segs[0]["station"], rms, calage(path, len(p16))


def main():
    for d in ("clips", "feat"):
        (W / d).mkdir(parents=True, exist_ok=True)
    n = garde()
    S = segments()
    par = defaultdict(list)
    for s in S:
        par[s["file"]].append(s)
    t = time.time()
    with ProcessPoolExecutor(4, mp_context=__import__("multiprocessing").get_context("fork")) as pool:
        r = list(pool.map(un, sorted(par.items())))
    print("extraction", round(time.time() - t))
    # référence : modèle actuel, mêmes plis
    from antenly_api.segmentation import classifier
    A, X = {}, {}
    for p in (W / "feat").glob("*.npz"):
        z = np.load(p)
        for i, a, x in zip(z["ids"], z["a"], z["x"]):
            A[str(i)], X[str(i)] = a, x
    st = sorted({s["station"] for s in S})
    mat = lambda rs: np.hstack([np.stack([A[s["id"]] for s in rs]), np.array([[s["station"] == q for q in st] for s in rs], float)])
    # ordre d'entraînement de la référence : fichiers triés par nom, puis ordre du manifeste
    S2 = sorted(S, key=lambda s: cle(s["file"]))
    pli, pred = plis(S), {}
    for k in range(K):
        tr = [s for s in S2 if pli[s["file"]] != k and not s["extra"]]
        va = [s for s in S2 if pli[s["file"]] == k and not s["extra"]]
        if not va:
            continue
        y = [s["class"] for s in tr]
        m = classifier.fit_softmax(mat(tr), y, [c for c in classifier.MODEL_CLASSES if c in set(y)])
        pr = classifier.predict_proba(m, mat(va))
        for s, q in zip(va, pr):
            pred[s["id"]] = m["classes"][int(q.argmax())]
    np.savez(W / "base.npz", ids=[s["id"] for s in S], a=np.stack([A[s["id"]] for s in S]), x=np.stack([X[s["id"]] for s in S]))
    (W / "ref.json").write_text(json.dumps(pred))
    ec = [q["duree_horodatee"] - q["duree_decodee"] for *_, q in r]
    diag = {"fichiers_presents": n, "secondes": round(time.time() - t),
            "heures_audio": round(sum(q["duree_decodee"] for *_, q in r) / 3600, 1),
            "fichiers_avec_trous": sum(q["trous"] > 0 for *_, q in r), "trous_total": sum(q["trous"] for *_, q in r),
            "retours_horodatage": sum(q["retours"] for *_, q in r),
            "debut_non_nul": sum(abs(q["debut"]) > 0.1 for *_, q in r),
            "ecart_s_horodate_moins_decode": {"max": round(max(ec), 2), "median": round(float(np.median(ec)), 3), "p90": round(float(np.percentile(ec, 90)), 2), "fichiers_sup_1s": sum(abs(e) > 1 for e in ec)}}
    (W / "calage.json").write_text(json.dumps(diag))
    (W / "rms.json").write_text(json.dumps({f: v for f, _, v, _ in r}))


if __name__ == "__main__":
    main()
