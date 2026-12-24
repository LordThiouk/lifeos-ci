"""Contrôle les règles de sortie du moteur sur chaque extrait mesuré ; seuls des comptes sortent.

anti.py <nom> [limite]
"""
import collections, json, os, shutil, subprocess, sys, time
from pathlib import Path

from antenly_api.eval import fingerprint as f

name, limit = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else None
t0, wd = time.time(), Path(os.environ["RESULT_DIR"]).resolve().parent / "anti"
shutil.rmtree(wd, ignore_errors=True)
wd.mkdir(parents=True)
binary = f.engine_binary()
cfg = f.engine_config(binary)
index = f.ensure_catalog(wd, binary)
refs = sorted((wd / "catalog").glob("*.wav"))
internal = wd / "internal.bin"
f.run_engine(binary, "--build-index", internal, "--origin", "internal", *refs)
total, bad, reasons, lowest = collections.Counter(), collections.Counter(), collections.Counter(), {}


def check(rows, origin, tag):
    for r in rows:
        total["extraits"] += 1
        if r["identified"]:
            total["identifiés"] += 1
            total["identifiés " + origin] += 1
            for key, field, floor in (("score", "score", cfg["score_threshold"]), ("trames", "concordant_frames", cfg["min_concordant_frames"]),
                                      ("ancres", "distinct_anchors", cfg["min_distinct_anchors"]), ("tranches", "time_buckets", cfg["min_time_buckets"])):
                bad["identifié sous le plancher : " + key] += r[field] < floor
                lowest[key] = min(lowest.get(key, r[field]), r[field])
            bad["identifié avec raison de refus"] += r["reason"] is not None
            bad["identifié sans référence"] += not r["id"]
            bad["identifié sans provenance exacte"] += r["provenance"] != origin
        else:
            total["non identifiés"] += 1
            reasons[r["reason"]] += 1
            total["refusés avec score au-dessus du seuil"] += r["score"] >= cfg["score_threshold"]
            bad["refusé sans raison"] += not r["reason"]
            bad["refusé avec une référence publiée"] += r["id"] is not None
            bad["candidat refusé de provenance fausse"] += r["candidate_id"] is not None and r["provenance"] != origin


for c in ["clean", "noise10db", "noise0db", "shift+50", "speed-1", "speed+1", "pitch-5", "pitch+5"]:
    q = f.known_queries_dir(wd, c, limit)
    check(f._batch_rows(binary, index, q, "k", "union")[0], "catalog", c)
    if c in ("clean", "noise10db"):
        check(f._batch_rows(binary, internal, q, "i", "union")[0], "internal", c)
    if c == "clean":
        trace = wd / "trace.txt"
        some = wd / "some"
        some.mkdir()
        for p in sorted(q.glob("*.wav"))[:1000]:
            shutil.copy(p, some)
        p = subprocess.run(["strace", "-f", "-qq", "-e", "trace=network", "-o", str(trace), str(binary), "--batch", str(index), str(some),
                            "--journal", str(wd / "j.jsonl"), "--report", str(wd / "r.jsonl"), "--engine", "union"], capture_output=True, check=False)
        text = trace.read_text()
        net = {"code": p.returncode, "extraits": len(list(some.glob("*.wav"))), "appels réseau": len([x for x in text.splitlines() if "(" in x]),
               "sockets internet": text.count("AF_INET")}
    shutil.rmtree(q)
neg = wd / "neg"
neg.mkdir()
if f.using_real_corpus():
    f._write_real_negatives(neg, limit or 20000, prefix="n")
else:
    for i in range(limit or 200):
        f.write_wav(neg / f"n-{i:06d}.wav", f.content(900000 + i, f.EXTRACT_SECONDS))
check(f._batch_rows(binary, index, neg, "n", "union")[0], "catalog", "hors catalogue")
rev = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
body = {"nom": name, "commit": rev, "banc": f.bench_label(), "secondes": round(time.time() - t0), "seuil_score": cfg["score_threshold"],
        "comptes": total, "violations": bad, "total_violations": sum(bad.values()), "minimums_identifiés": lowest, "raisons_de_refus": reasons, "réseau": net}
(Path(os.environ["RESULT_DIR"]) / f"{name}.json").write_text(json.dumps(body, ensure_ascii=False, indent=1))
print(name, sum(bad.values()))
