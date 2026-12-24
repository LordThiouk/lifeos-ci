"""Compare deux commits du dépôt cible : mêmes entrées, mêmes sorties, octet pour octet.

identity.py <nom> <commit de référence> [limite]
Chaque côté construit son binaire et ses extraits avec son propre code, dans le même dossier de travail,
l'un après l'autre. Seuls des condensés et des comptes sortent.
"""
import hashlib, json, os, shutil, subprocess, sys, time
from pathlib import Path

CONDITIONS = ["clean", "noise10db", "noise0db", "shift+50", "speed-1", "speed+1", "pitch-5", "pitch+5"]


def sha(*parts):
    h = hashlib.sha256()
    for p in parts:
        h.update(p if isinstance(p, bytes) else str(p).encode())
        h.update(b"\0")
    return h.hexdigest()[:24]


def tree(d, pat="*.wav"):
    return sha(*[x for f in sorted(d.glob(pat)) for x in (f.name, f.read_bytes())])


def side(wd, limit):
    from antenly_api.eval import fingerprint as f

    out, n = {}, {}
    binary = f.engine_binary()
    run = lambda *a: f.run_engine(binary, *a).stdout
    out["configuration"] = sha(run("--config"), run("--configs"))
    index = f.ensure_catalog(wd, binary)
    refs = sorted((wd / "catalog").glob("*.wav"))
    n["references"] = len(refs)
    out["audio catalogue"] = tree(wd / "catalog")
    out["index"] = sha(index.read_bytes())
    out["description index"] = sha(run("--index-info", index))
    out["empreintes"] = sha(*[run("--fingerprint", r) for r in refs])

    def batch(tag, qdir, extra=()):
        rows, summary = f._batch_rows(binary, index, qdir, tag, "union", list(extra))
        n[tag] = len(rows)
        n[tag + " identifiés"] = sum(bool(r["identified"]) for r in rows)
        out["résultats " + tag] = sha(*[json.dumps(r, sort_keys=True) for r in rows])
        return rows

    for c in CONDITIONS:
        q = f.known_queries_dir(wd, c, limit)
        out["extraits " + c] = tree(q)
        rows = batch(c, q)
        if c == "clean":
            pairs = wd / "pairs.tsv"
            files = sorted(q.glob("*.wav"))
            pairs.write_text("".join(f"{refs[i % len(refs)]}\t{p}\n" for i, p in enumerate(files)))
            out["scores par paire"] = sha(run("--score-pairs", pairs))
            sample = files[:: max(1, len(files) // 300)]
            p = subprocess.run([str(binary), "--serve", str(index), "--engine", "landmark"], input="".join(f"{s}\n" for s in sample),
                               capture_output=True, text=True, check=False)
            n["service réponses"] = len(p.stdout.splitlines())
            assert p.returncode == 0 and n["service réponses"] == len(sample)
            out["service"] = sha(p.returncode, p.stdout)
        shutil.rmtree(q)
    neg = wd / "neg"
    neg.mkdir()
    if f.using_real_corpus():
        f._write_real_negatives(neg, limit or 20000, prefix="n")
    else:
        for i in range(limit or 200):
            f.write_wav(neg / f"n-{i:06d}.wav", f.content(900000 + i, f.EXTRACT_SECONDS))
    out["extraits hors catalogue"] = tree(neg)
    batch("hors catalogue", neg)
    shutil.rmtree(neg)
    for flag, values in (("--fanout", (2, 16)), ("--peak-cap", (8,))):
        for v in values:
            idx = wd / "x.bin"
            run("--build-index", idx, flag, v, *refs)
            out[f"index {flag} {v}"] = sha(idx.read_bytes())
            idx.unlink()
    return {"condenses": out, "comptes": n}


if sys.argv[1] == "--side":
    wd = Path(sys.argv[2])
    shutil.rmtree(wd, ignore_errors=True)
    wd.mkdir(parents=True)
    print(json.dumps(side(wd, int(sys.argv[3]) or None)))
    sys.exit()

name, base = sys.argv[1:3]
limit = sys.argv[3] if len(sys.argv) > 3 else "0"
root = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
tmp = Path(os.environ["RESULT_DIR"]).resolve().parent
ref = tmp / "reference"
subprocess.run(["git", "worktree", "add", "-q", "--detach", str(ref), base], check=True, cwd=root)
t0, res, bins = time.time(), {}, {}
for label, top in (("avant", ref), ("apres", root)):
    env = {**os.environ, "PYTHONPATH": str(top / "api/src")}
    env.pop("CARGO_TARGET_DIR", None)
    p = subprocess.run([sys.executable, __file__, "--side", str(tmp / "travail"), limit], cwd=top / "api", env=env,
                       capture_output=True, text=True, check=False)
    if p.returncode:
        import re
        sys.exit(label + " : " + " ".join(re.findall(r"\b[A-Z]\w*(?:Error|Exception)\b|line \d+", p.stderr)[-12:]))
    res[label] = json.loads(p.stdout)
rev = lambda top: subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=top, text=True).strip()
a, b = res["avant"]["condenses"], res["apres"]["condenses"]
body = {"nom": name, "avant": rev(ref), "apres": rev(root), "coeurs": os.cpu_count(), "secondes": round(time.time() - t0),
        "identique": a == b and res["avant"]["comptes"] == res["apres"]["comptes"],
        "controles": len(a), "differences": sorted(k for k in set(a) | set(b) if a.get(k) != b.get(k)),
        "comptes": res["apres"]["comptes"], "condenses": b}
subprocess.run(["git", "worktree", "remove", "--force", str(ref)], check=True, cwd=root)
(Path(os.environ["RESULT_DIR"]) / f"{name}.json").write_text(json.dumps(body, ensure_ascii=False, indent=1))
print(name, "identique" if body["identique"] else "DIFFÉRENT")
