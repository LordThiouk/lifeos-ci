#!/usr/bin/env python3
"""Capture continue de flux en direct : une connexion par flux, sans reprise à chaud.

Les adresses sont lues dans le dépôt cible (docs/streams.md), jamais écrites ici.
L'audio reste dans $PRIVE_DIR/depot ; $RESULT_DIR ne reçoit que des chiffres.
"""
import hashlib, json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path

VOULU = {"rfm": "RFM 94.0", "zikfm": "Zik FM", "sudfm": "Sud FM", "afiafm": "Afia FM",
         "lovefm": "Love FM", "rtsmatam": "RTS Matam"}
DUREE = int(os.environ.get("CAPTURE_S", "3900"))     # demandé par connexion
MINIMUM = int(os.environ.get("MINIMUM_S", "3780"))   # 2 min de début écartées + 1 h
ESSAIS = 3


def adresses(texte):
    out = {}
    for ligne in texte.splitlines():
        cases = [c.strip() for c in ligne.split("|")]
        if len(cases) < 4:
            continue
        url = re.search(r"`((?:https?|file)://[^`\s]+)`", cases[3])
        if not url:
            continue
        for nom, titre in VOULU.items():
            if titre in cases[2] and nom not in out:
                out[nom] = url.group(1)
    if set(out) != set(VOULU):
        sys.exit("adresses introuvables : %d sur %d" % (len(out), len(VOULU)))
    return out


def duree_decodee(path):
    """Durée réellement décodée, en secondes."""
    r = subprocess.run(["ffmpeg", "-v", "error", "-nostats", "-i", str(path), "-ac", "1",
                        "-ar", "8000", "-f", "s16le", "-"], stdout=subprocess.PIPE,
                       stderr=subprocess.DEVNULL)
    return len(r.stdout) / 16000


def silences(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af",
                        "silencedetect=noise=-40dB:d=10", "-f", "null", "-"],
                       capture_output=True, text=True, errors="replace")
    return sum(float(x) for x in re.findall(r"silence_duration: ([0-9.]+)", r.stderr))


def une(nom, url, depot):
    final = depot / f"{nom}.opus"
    for essai in range(1, ESSAIS + 1):
        debut = datetime.now(timezone.utc)
        part = depot / f"{nom}.part.opus"
        curl = subprocess.Popen(
            ["curl", "-sL", "--max-time", str(DUREE), "--connect-timeout", "20",
             "--speed-limit", "500", "--speed-time", "20", url],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", "pipe:0", "-vn", "-ac", "1",
                        "-c:a", "libopus", "-b:a", "24k", "-application", "voip", str(part)],
                       stdin=curl.stdout, stderr=subprocess.DEVNULL)
        curl.stdout.close()
        curl.wait()
        secondes = duree_decodee(part) if part.exists() else 0.0
        if secondes >= MINIMUM:
            part.rename(final)
            return {"ok": True, "essais": essai, "secondes": round(secondes),
                    "silence_s": round(silences(final)),
                    "fin": "durée demandée" if curl.returncode == 28 else f"code {curl.returncode}"}, {
                "station": nom, "file": final.name, "start_utc": debut.strftime("%Y-%m-%dT%H:%M:%SZ"),
                "seconds": round(secondes), "start_ms": 120000,
                "sha256": hashlib.sha256(final.read_bytes()).hexdigest()}
        part.unlink(missing_ok=True)
        time.sleep(10)
    return {"ok": False, "essais": ESSAIS, "secondes": round(secondes),
            "code_curl": curl.returncode}, None


def main():
    depot = Path(os.environ["PRIVE_DIR"]) / "depot"
    depot.mkdir(parents=True, exist_ok=True)
    urls = adresses(Path("docs/streams.md").read_text(encoding="utf-8"))
    with ThreadPoolExecutor(len(urls)) as pool:
        faits = dict(zip(urls, pool.map(lambda n: une(n, urls[n], depot), urls)))
    index = [f for _, f in faits.values() if f]
    (depot / "index.json").write_text(json.dumps(index, indent=1), encoding="utf-8")
    bilan = {"stations": {n: s for n, (s, _) in faits.items()}, "reussies": len(index),
             "heure_utc": datetime.now(timezone.utc).hour}
    Path(os.environ["RESULT_DIR"], "capture.json").write_text(json.dumps(bilan), encoding="utf-8")
    return 0 if len(index) == len(urls) else 1


if __name__ == "__main__":
    sys.exit(main())
