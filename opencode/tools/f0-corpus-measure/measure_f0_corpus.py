#!/usr/bin/env python3
"""Mesures ISC-1..5 Criteria exacts sur corpus HF réel (tip 52c105e0)."""
from __future__ import annotations

import json
import os
import subprocess
import sys
import time
import wave
from pathlib import Path

import numpy as np

# preannot vient du checkout antenly : $PREANNOT_ROOT = scripts/corpus
_root = Path(os.environ.get("PREANNOT_ROOT") or Path(__file__).resolve().parent)
sys.path.insert(0, str(_root))
from preannot import engine, fprint  # noqa: E402

SR = fprint.SR
CORPUS = Path(os.environ.get("ANTENLY_CORPUS_DIR") or os.environ.get("PREANNOT_CORPUS") or "/data/corpus")
OUT = Path(os.environ.get("PREANNOT_OUT") or "/tmp/f0-out")
OUT.mkdir(parents=True, exist_ok=True)

# 3 fichiers distincts (stations) + 1 leurre hors index + 1 cible ISC-5 (~1 h)
FILES_ISC = [
    "gha/41476977134/radio-slice-2-41476977134/lovefm/lovefm_s2_20261102T155944Z.opus",
    "gha/41476977134/radio-slice-2-41476977134/sudfm/sudfm_s2_20261102T155944Z.opus",
    "gha/41476977134/radio-slice-2-41476977134/zikfm/zikfm_s2_20261102T155944Z.opus",
]
LEURRE = "gha/41530389694/radio-slice-3-41530389694/lovefm/lovefm_s3_20261102T214031Z.opus"
SPEED_FILE = FILES_ISC[0]  # ~3600 s

# 30 fenêtres / 3 fichiers = 10 par fichier, 4 s, espacées
def windows_for_file(dur_s: float, n: int = 10) -> list[float]:
    # garde 4s de marge en fin; commence à 30s pour éviter intros
    start = 30.0
    end = max(start + 4.0, min(dur_s - 5.0, 600.0))  # borné 10 min pour ISC-1..4
    if end - start < 4.0 * n:
        end = min(dur_s - 5.0, start + 4.0 * n + 50)
    xs = np.linspace(start, end - 4.0, n)
    return [round(float(x), 2) for x in xs]


def write_wav(path: Path, pcm: np.ndarray) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = (np.clip(pcm, -1.0, 1.0) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(frames.tobytes())
    return path


def bruit_snr(pcm: np.ndarray, snr_db: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    bruit = rng.standard_normal(pcm.size).astype(np.float32)
    ps = float(np.mean(pcm.astype(np.float64) ** 2)) + 1e-12
    pb = float(np.mean(bruit.astype(np.float64) ** 2)) + 1e-12
    bruit *= (ps / 10 ** (snr_db / 10) / pb) ** 0.5
    return (pcm + bruit).astype(np.float32)


def mp3_64k_mono(tmp: Path, pcm: np.ndarray, tag: str) -> np.ndarray:
    wav = write_wav(tmp / f"{tag}.wav", pcm)
    mp3 = tmp / f"{tag}.mp3"
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-b:a", "64k", "-ac", "1", str(mp3)],
        check=True,
    )
    return fprint.pcm_from_path(mp3)


def stretche(pcm: np.ndarray, facteur: float) -> np.ndarray:
    n = pcm.size
    cible = int(np.rint(n * facteur))
    source = np.linspace(0.0, 1.0, n, endpoint=False)
    return np.interp(np.linspace(0.0, 1.0, cible, endpoint=False), source, pcm).astype(np.float32)


def resolve(rel: str) -> Path:
    p = CORPUS / rel
    if p.is_file():
        return p
    # montage à plat par nom
    matches = list(CORPUS.rglob(Path(rel).name))
    if matches:
        return matches[0]
    raise FileNotFoundError(rel)


def load_pcm(rel: str, max_s: float | None = None) -> tuple[np.ndarray, float, str]:
    path = resolve(rel)
    if max_s is None:
        pcm = fprint.pcm_from_path(path)
    else:
        pcm = fprint.pcm_from_path(path, start_s=0.0, dur_s=max_s)
    return pcm, float(len(pcm) / SR), path.name


def measure_isc1_to_4() -> dict:
    tmp = OUT / "tmp"
    tmp.mkdir(parents=True, exist_ok=True)
    # Charger 3 refs (max 10 min pour vitesse) + leurre
    refs = []
    all_windows: list[tuple[int, float, np.ndarray]] = []  # file_idx, start_s, query_pcm_clean slice handled later
    details_isc1 = []
    for i, rel in enumerate(FILES_ISC):
        pcm, dur, name = load_pcm(rel, max_s=620.0)
        ref = fprint.fingerprints(pcm)
        refs.append((rel, name, pcm, dur, ref))
        for start_s in windows_for_file(dur, 10):
            all_windows.append((i, start_s))
        print(f"loaded ref[{i}] {name} dur_used={dur:.1f}s frames={ref.n_frames} hashes={len(ref.hashes)}", flush=True)

    assert len(all_windows) == 30, len(all_windows)

    # ISC-1
    ok1 = 0
    for file_i, start_s in all_windows:
        _rel, _name, pcm, _dur, ref = refs[file_i]
        query = pcm[int(start_s * SR): int((start_s + 4.0) * SR)]
        hits = fprint.probe(query, ref)
        good = False
        detail = {"file": file_i, "start_s": start_s}
        if hits:
            offset_s, votes = hits[0]
            good = abs(offset_s - start_s) <= 0.5 and votes >= fprint.PROBE_MIN_VOTES
            detail.update({"offset_s": round(offset_s, 3), "votes": int(votes), "ok": good})
        else:
            detail.update({"hits": 0, "ok": False})
        details_isc1.append(detail)
        ok1 += int(good)
    rate1 = ok1 / 30.0

    # ISC-2 same windows, mp3 64k + bruit 10dB, seuil PROBE_MIN_VOTES
    ok2 = 0
    details_isc2 = []
    for n, (file_i, start_s) in enumerate(all_windows):
        _rel, _name, pcm, _dur, ref = refs[file_i]
        brut = bruit_snr(pcm[int(start_s * SR): int((start_s + 4.0) * SR)].copy(), 10.0, seed=123 + n)
        requete = mp3_64k_mono(tmp, brut, f"isc2_{n}")
        hits = fprint.probe(requete, ref)
        good = False
        detail = {"file": file_i, "start_s": start_s}
        if hits:
            offset_s, votes = hits[0]
            good = abs(offset_s - start_s) <= 0.5 and votes >= fprint.PROBE_MIN_VOTES
            detail.update({"offset_s": round(offset_s, 3), "votes": int(votes), "ok": good})
        else:
            detail.update({"hits": 0, "ok": False})
        details_isc2.append(detail)
        ok2 += int(good)
    rate2 = ok2 / 30.0

    # Proper ISC-3: stretch each file's loaded pcm fully
    rates3 = {}
    details_isc3 = {}
    for facteur in (0.97, 1.03):
        ok = 0
        dets = []
        stretched = []
        for rel, name, pcm, dur, ref in refs:
            stretched.append(stretche(pcm, facteur))
        for file_i, start_s in all_windows:
            etire = stretched[file_i]
            ref = refs[file_i][4]
            position = int(np.rint(start_s * facteur * SR))
            requete = etire[position: position + int(4.0 * SR)]
            hits = fprint.probe(requete, ref)
            attendu = start_s - (facteur - 1.0) * 2.0
            good = False
            detail = {"file": file_i, "start_s": start_s}
            if hits:
                offset_s, votes = hits[0]
                good = abs(offset_s - attendu) <= 0.5 and votes >= fprint.PROBE_MIN_VOTES
                detail.update({"offset_s": round(offset_s, 3), "attendu": round(attendu, 3), "votes": int(votes), "ok": good})
            else:
                detail.update({"hits": 0, "ok": False})
            dets.append(detail)
            ok += int(good)
        rates3[str(facteur)] = {"ok": ok, "total": 30, "rate": ok / 30.0}
        details_isc3[str(facteur)] = dets

    # ISC-4: 20 fenêtres leurre, 0 détection > PROBE_MIN_VOTES against index of 3 files
    leurre_pcm, leurre_dur, leurre_name = load_pcm(LEURRE, max_s=200.0)
    # Build combined index from 3 refs via engine OR probe each and take max votes
    # Criteria: query from file absent from index — probe against each ref / combined
    # Use engine.RefIndex with 3 contents
    index = engine.RefIndex()
    for rel, name, pcm, dur, ref in refs:
        index.add(ref.hashes, ref.anchors.astype(np.int64), content=name)
    index.freeze()

    win4 = windows_for_file(min(leurre_dur, 180.0), 20)
    assert len(win4) == 20
    fp_count = 0
    details_isc4 = []
    for start_s in win4:
        query = leurre_pcm[int(start_s * SR): int((start_s + 4.0) * SR)]
        # Also check fprint.probe against each ref (admission = PROBE_MIN_VOTES)
        max_votes = 0
        best = None
        for rel, name, pcm, dur, ref in refs:
            hits = fprint.probe(query, ref)
            if hits:
                offset_s, votes = hits[0]
                if votes > max_votes:
                    max_votes = int(votes)
                    best = {"against": name, "offset_s": round(offset_s, 3), "votes": int(votes)}
        # Detection above admission threshold
        over = max_votes >= fprint.PROBE_MIN_VOTES
        fp_count += int(over)
        details_isc4.append({"start_s": start_s, "max_votes": max_votes, "over_threshold": over, "best": best})

    return {
        "isc1": {
            "ok": ok1,
            "total": 30,
            "rate": rate1,
            "threshold": 0.95,
            "pass": rate1 >= 0.95,
            "files": FILES_ISC,
            "probe_min_votes": fprint.PROBE_MIN_VOTES,
            "details": details_isc1,
        },
        "isc2": {
            "ok": ok2,
            "total": 30,
            "rate": rate2,
            "threshold": 0.85,
            "pass": rate2 >= 0.85,
            "details": details_isc2,
        },
        "isc3": {
            "rates": rates3,
            "threshold": 0.85,
            "pass": all(v["rate"] >= 0.85 for v in rates3.values()),
            "details": details_isc3,
        },
        "isc4": {
            "false_positives": fp_count,
            "total": 20,
            "threshold_votes": fprint.PROBE_MIN_VOTES,
            "pass": fp_count == 0,
            "leurre": LEURRE,
            "details": details_isc4,
        },
    }


def measure_isc5() -> dict:
    """Même phases que preannot.replay.run_speed sur 1 h réelle."""
    path = resolve(SPEED_FILE)
    timings = {}
    started = time.perf_counter()
    pcm = fprint.pcm_from_path(path)
    timings["decode_s"] = time.perf_counter() - started

    started = time.perf_counter()
    prints = fprint.fingerprints(pcm)
    timings["fingerprint_s"] = time.perf_counter() - started

    stream = engine.Stream(
        fid=str(path.name),
        fps=fprint.FPS,
        n_frames=prints.n_frames,
        hashes=prints.hashes,
        anchors=prints.anchors.astype(np.int64),
        dur_s=prints.dur_s,
    )
    index = engine.RefIndex()
    started = time.perf_counter()
    index.add(prints.hashes, prints.anchors.astype(np.int64), content=path.name)
    index.freeze()
    timings["index_s"] = time.perf_counter() - started

    started = time.perf_counter()
    contents = engine.self_repeats([stream], fps=fprint.FPS)
    timings["self_repeats_s"] = time.perf_counter() - started

    started = time.perf_counter()
    passages = engine.detect(stream, index, fps=fprint.FPS)
    timings["detect_s"] = time.perf_counter() - started

    total_s = sum(timings.values())
    ratio = total_s / max(1e-6, prints.dur_s)
    summary = {
        "file_name": path.name,
        "source": "explicite_corpus_hf",
        "file_rel": SPEED_FILE,
        "dur_s": round(prints.dur_s, 2),
        "n_frames": prints.n_frames,
        "n_hashes": len(prints.hashes),
        "n_contents": len(contents),
        "n_passages": len(passages),
        "phases_s": {k: round(v, 3) for k, v in timings.items()},
        "total_s": round(total_s, 3),
        "realtime_ratio": round(ratio, 3),
        "threshold": 0.1,
        "pass": ratio <= 0.1,
    }
    (OUT / "speed.json").write_text(json.dumps(summary, ensure_ascii=False, indent=1), encoding="utf-8")
    return summary


def main() -> int:
    print(f"CORPUS={CORPUS} exists={CORPUS.is_dir()}", flush=True)
    if CORPUS.is_dir():
        n = sum(1 for _ in CORPUS.rglob("*.opus"))
        print(f"opus_files_under_corpus={n}", flush=True)
    print("=== ISC-1..4 ===", flush=True)
    r14 = measure_isc1_to_4()
    print("=== ISC-5 ===", flush=True)
    r5 = measure_isc5()
    report = {
        "tip": "52c105e090588405261af7971b5320f48414da0b",
        "criteria": "F0 exact ISC-1..5",
        "probe_min_votes": fprint.PROBE_MIN_VOTES,
        "corpus_repo": "LordThiouk/antenly-corpus",
        "isc1": {k: v for k, v in r14["isc1"].items() if k != "details"},
        "isc2": {k: v for k, v in r14["isc2"].items() if k != "details"},
        "isc3": {k: v for k, v in r14["isc3"].items() if k != "details"},
        "isc4": {k: v for k, v in r14["isc4"].items() if k != "details"},
        "isc5": r5,
        "pass_all": all(
            [
                r14["isc1"]["pass"],
                r14["isc2"]["pass"],
                r14["isc3"]["pass"],
                r14["isc4"]["pass"],
                r5["pass"],
            ]
        ),
        "details": {
            "isc1": r14["isc1"]["details"],
            "isc2": r14["isc2"]["details"],
            "isc3": r14["isc3"]["details"],
            "isc4": r14["isc4"]["details"],
        },
    }
    outp = OUT / "f0-corpus-measures.json"
    outp.write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding="utf-8")
    # print summary without huge details
    summary = {k: v for k, v in report.items() if k != "details"}
    print("=== SUMMARY ===", flush=True)
    print(json.dumps(summary, ensure_ascii=False, indent=1), flush=True)
    print(f"WROTE {outp}", flush=True)
    return 0 if report["pass_all"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
