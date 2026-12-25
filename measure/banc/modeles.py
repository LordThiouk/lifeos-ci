"""Étape 2 : une brique ouverte par appel. modeles.py <nom> [chrono]"""
import json, math, os, resource, sys, time
import numpy as np
from commun import *

NOM = sys.argv[1]
os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "3")
os.environ.setdefault("HF_HUB_DISABLE_PROGRESS_BARS", "1")
INFO = {}


def norme(p, gain):
    return np.clip(p.astype(np.float32) / 32768 * gain, -1, 1)


def fen(x, sr, l, h=None, mini=0.0):
    """Fenêtres de l s ; la dernière est complétée par des zéros. Rend aussi la part utile."""
    n, h = int(l * sr), int((h or l) * sr)
    x = x if len(x) else np.zeros(1, np.float32)
    out, u = [], []
    for d in range(0, max(1, len(x)), h):
        c = x[d: d + n]
        if d and len(c) < max(mini, 0.2 * l) * sr:
            break
        u.append(len(c) / n)
        out.append(np.pad(c, (0, n - len(c))))
    return np.stack(out), np.array(u)


def moy(e, u):
    p = u / u.sum()
    m = (e * p[:, None]).sum(0)
    return np.concatenate([m, np.sqrt(((e - m) ** 2 * p[:, None]).sum(0))]).astype(np.float32)


def hf_info(repo):
    from huggingface_hub import HfApi
    i = HfApi().model_info(repo, token=False)
    INFO.update({"modele": repo, "licence_poids": (i.card_data or {}).get("license"), "revision": i.sha})


def reech(x, a, b):
    import torch, torchaudio
    return torchaudio.functional.resample(torch.from_numpy(x), a, b).numpy()


def taille(m):
    INFO["parametres_M"] = round(sum(p.numel() for p in m.parameters()) / 1e6, 1)


def charge():
    if NOM == "yamnet":
        import tensorflow as tf, tensorflow_hub as hub
        tf.config.threading.set_intra_op_parallelism_threads(1); tf.config.threading.set_inter_op_parallelism_threads(1)
        m = hub.load("https://tfhub.dev/google/yamnet/1")
        INFO.update({"modele": "google/yamnet/1", "licence_poids": "apache-2.0", "parametres_M": 3.7})
        def f(x):
            x = x if len(x) >= 15600 else np.pad(x, (0, 15600 - len(x)))
            s, e, _ = m(tf.constant(x))
            return e.numpy(), s.numpy()
        return 16, f
    import torch
    torch.set_num_threads(1); torch.set_grad_enabled(False)
    if NOM == "panns":
        from panns_inference.models import Cnn14
        m = Cnn14(sample_rate=32000, window_size=1024, hop_size=320, mel_bins=64, fmin=50, fmax=14000, classes_num=527)
        m.load_state_dict(torch.load(os.environ["PANNS"], map_location="cpu", weights_only=False)["model"]); m.eval(); taille(m)
        INFO.update({"modele": "PANNs Cnn14_mAP=0.431", "licence_poids": "cc-by-4.0", "licence_code": "mit"})
        def f(x):
            w, u = fen(x, 32000, 10)
            r = [m(torch.from_numpy(w[i: i + 1, : max(32000, int(math.ceil(u[i] * 320000)))]), None) for i in range(len(w))]
            return np.concatenate([q["embedding"].numpy() for q in r]), np.concatenate([q["clipwise_output"].numpy() for q in r]), u
        return 32, f
    if NOM == "mn10":
        import contextlib, io
        os.chdir("/tmp/EfficientAT"); sys.path.insert(0, "/tmp/EfficientAT")
        from models.mn.model import get_model
        from models.preprocess import AugmentMelSTFT
        with contextlib.redirect_stdout(io.StringIO()):
            m = get_model(pretrained_name="mn10_as", num_classes=527).eval()
        mel = AugmentMelSTFT(n_mels=128, sr=32000, win_length=800, hopsize=320).eval(); taille(m)
        INFO.update({"modele": "EfficientAT mn10_as", "licence_poids": "mit"})
        def f(x):
            w, u = fen(x, 32000, 10)
            e, s = [], []
            for i in range(len(w)):
                h = m.features(mel(torch.from_numpy(w[i: i + 1, : max(32000, int(math.ceil(u[i] * 320000)))])).unsqueeze(0))
                e.append(h.mean((2, 3)).numpy()); s.append(torch.sigmoid(m.classifier(h)).reshape(1, -1).numpy())
            return np.concatenate(e), np.concatenate(s), u
        return 32, f
    if NOM == "ast":
        from transformers import ASTFeatureExtractor, ASTForAudioClassification
        r = "MIT/ast-finetuned-audioset-10-10-0.4593"; hf_info(r)
        fe, m = ASTFeatureExtractor.from_pretrained(r), ASTForAudioClassification.from_pretrained(r).eval(); taille(m)
        def f(x):
            w, u = fen(x, 16000, 10.24)
            e, s = [], []
            for i in range(len(w)):
                c = w[i, : max(8000, int(math.ceil(u[i] * w.shape[1])))]
                h = m.audio_spectrogram_transformer(fe(c, sampling_rate=16000, return_tensors="pt").input_values).pooler_output
                e.append(h.numpy()); s.append(torch.sigmoid(m.classifier(h)).numpy())
            return np.concatenate(e), np.concatenate(s), u
        return 16, f
    if NOM == "clap":
        from transformers import ClapModel, ClapProcessor
        r = "laion/larger_clap_music_and_speech"; hf_info(r)
        pr, m = ClapProcessor.from_pretrained(r), ClapModel.from_pretrained(r).eval()
        INFO["parametres_M"] = round(sum(p.numel() for p in m.audio_model.parameters()) / 1e6, 1)
        def f(x):
            y = reech(x, 32000, 48000)
            w, u = fen(y, 48000, 10)
            e = []
            for i in range(len(w)):
                c = w[i, : max(24000, int(math.ceil(u[i] * 480000)))]
                q = pr.feature_extractor(c, sampling_rate=48000, return_tensors="pt")
                e.append(m.get_audio_features(input_features=q["input_features"], is_longer=q.get("is_longer")).numpy())
            return np.concatenate(e), None, u
        return 32, f
    if NOM == "whisper":
        from transformers import WhisperFeatureExtractor, WhisperModel
        r = "openai/whisper-small"; hf_info(r)
        fe, m = WhisperFeatureExtractor.from_pretrained(r), WhisperModel.from_pretrained(r).encoder.eval(); taille(m)
        def f(x):
            w, u = fen(x, 16000, 30)
            e = []
            for i in range(len(w)):
                h = m(fe(w[i], sampling_rate=16000, return_tensors="pt").input_features).last_hidden_state[0]
                h = h[: max(5, int(math.ceil(u[i] * 1500)))].numpy()
                e.append(np.concatenate([h.mean(0), h.std(0)]))
            return np.stack(e), None, u
        return 16, f
    if NOM == "ecapa":
        from speechbrain.inference.speaker import EncoderClassifier
        r = "speechbrain/spkrec-ecapa-voxceleb"; hf_info(r)
        m = EncoderClassifier.from_hparams(source=r, savedir="/tmp/ecapa", run_opts={"device": "cpu"}); taille(m)
        def f(x):
            w, u = fen(x, 16000, 3, 3 if len(x) > 40 * 16000 else 1.5, 1.0)
            e = m.encode_batch(torch.from_numpy(w.astype(np.float32)))[:, 0].numpy()
            return e / (np.linalg.norm(e, axis=1, keepdims=True) + 1e-9), None, u
        return 16, f
    raise SystemExit("modèle inconnu")


def voix(e):
    """Diversité des voix : distances entre fenêtres de 3 s, nombre de groupes, alternances."""
    if len(e) < 2:
        return np.zeros(6, np.float32)
    c = e @ e.T
    iu = np.triu_indices(len(e), 1)
    g = []
    for v in e:
        s = [float(v @ (q / np.linalg.norm(q))) for q in g]
        if s and max(s) > 0.45:
            g[int(np.argmax(s))] += v
        else:
            g.append(v.copy())
    suiv = np.array([c[i, i + 1] for i in range(len(e) - 1)])
    return np.array([c[iu].mean(), c[iu].std(), np.percentile(c[iu], 10), len(g) / math.log(1 + len(e)), (suiv < 0.35).mean(), suiv.mean()], np.float32)


def traite(s, sr, f, gain):
    m = json.loads((W / f"clips/{s['id']}.json").read_text())
    x = np.load(W / f"clips/{s['id']}.{sr}.npy")
    d = (s["end_ms"] - s["start_ms"]) / 1000
    seul = norme(x[int(m["avant"] * 16000): int((m["avant"] + d) * 16000)], gain) if sr == 16 else norme(x, gain)
    out = {}
    if NOM == "yamnet":
        e, p = f(seul)
        out["s"] = np.concatenate([e.mean(0), e.std(0), p.mean(0), p.max(0)])
        e, p = f(norme(x, gain))
        out["c"] = np.concatenate([e.mean(0), e.std(0), p.mean(0)])
    elif NOM == "ecapa":
        e, _, u = f(seul)
        out["s"] = np.concatenate([e.mean(0), voix(e)])
        if s["class"] == "parole":  # contexte utile au type d'émission seulement
            e, _, u = f(norme(x, gain))
            out["c"] = np.concatenate([e.mean(0), voix(e)])
    else:
        e, p, u = f(seul)
        out["s"] = np.concatenate([moy(e, u)] + ([] if p is None else [moy(p, u)]))
        if NOM == "whisper" and s["class"] == "parole":
            y = norme(x, gain)
            e, _, u = f(y)
            out["c"] = moy(e, u)
    return {k: v.astype(np.float32) for k, v in out.items()}


def ouvrier(bloc):
    global ETAT
    try:
        ETAT
    except NameError:
        ETAT = charge()
    sr, f = ETAT
    rms = json.loads((W / "rms.json").read_text())
    for s in bloc:
        g = 10 ** ((CIBLE_DB - rms[s["file"]]) / 20)
        np.savez(W / f"emb/{NOM}/{s['id']}.npz", **traite(s, sr, f, g))
    return len(bloc)


def chrono(S):
    t = time.time(); sr, f = charge(); ch = time.time() - t
    rms = json.loads((W / "rms.json").read_text())
    q = [s for s in S if s["class"] == "parole" and s["end_ms"] - s["start_ms"] > 9000][:12]
    xs = []
    for s in q:
        x = np.load(W / f"clips/{s['id']}.{sr}.npy"); m = json.loads((W / f"clips/{s['id']}.json").read_text())
        if sr == 16:
            x = x[int(m["avant"] * 16000): int((m["avant"] + (s["end_ms"] - s["start_ms"]) / 1000) * 16000)]
        xs.append(norme(x, 10 ** ((CIBLE_DB - rms[s["file"]]) / 20)))
    f(xs[0])
    t, c = time.time(), time.process_time()
    for x in xs:
        f(x)
    aud = sum(len(x) for x in xs) / (sr * 1000)
    INFO.update({"chargement_s": round(ch, 1), "s_mur_par_minute_audio": round((time.time() - t) / aud * 60, 2), "s_cpu_par_minute_audio": round((time.process_time() - c) / aud * 60, 2),
                 "fois_temps_reel_1_coeur": round(aud / (time.time() - t), 1), "ram_max_Mo": round(resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024)})
    (W / f"info-{NOM}.json").write_text(json.dumps(INFO))


def decalage(files):
    """Contrôle du calage : score parole et musique de YAMNet sur le fichier entier, étiquettes décalées de δ secondes."""
    import subprocess
    global ETAT
    try:
        ETAT
    except NameError:
        ETAT = charge()
    _, f = ETAT
    rms = json.loads((W / "rms.json").read_text())
    for rel in files:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-i", CORPUS / rel, "-ac", "1", "-ar", "16000", "-f", "s16le", "-"], capture_output=True, check=True).stdout
        x = norme(np.frombuffer(raw, "<i2"), 10 ** ((CIBLE_DB - rms[rel]) / 20))
        P, pas = [], 16000 * 480  # blocs multiples du pas de 0,48 s
        for d in range(0, len(x), pas):
            y = x[d: d + pas + 7920]
            if len(y) < 15600:
                break
            p = f(y)[1][: 1000]
            P.append(np.stack([p[:, 0:4].max(1), np.maximum(p[:, 132:277].max(1), p[:, 24:32].max(1)), p[:, 494]], 1))
        np.save(W / f"trame/{cle(rel)}.npy", np.concatenate(P).astype(np.float32))


def main():
    from concurrent.futures import ProcessPoolExecutor
    import multiprocessing as mp
    S = segments()
    if len(sys.argv) > 2 and sys.argv[2] == "chrono":
        return chrono(S)
    (W / f"emb/{NOM}").mkdir(parents=True, exist_ok=True); (W / "trame").mkdir(exist_ok=True)
    t = time.time()
    with ProcessPoolExecutor(4, mp_context=mp.get_context("spawn")) as pool:
        list(pool.map(ouvrier, [S[i::64] for i in range(64)]))
        if NOM == "yamnet" and not os.environ.get("LISTE"):
            F = fichiers()
            list(pool.map(decalage, [F[i::32] for i in range(32)]))
    print(NOM, round(time.time() - t))


if __name__ == "__main__":
    main()
