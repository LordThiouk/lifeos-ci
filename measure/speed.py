"""Compare la vitesse de deux commits sur le même runner, en alternance. speed.py <nom> <commit de référence>"""
import json, os, re, subprocess, sys
from pathlib import Path

name, base = sys.argv[1:3]
root = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
ref = Path(os.environ["RESULT_DIR"]).resolve().parent / "ref"
subprocess.run(["git", "worktree", "add", "-q", "--detach", str(ref), base], check=True, cwd=root)
out = {"avant": [], "apres": []}
for _ in range(4):
    for label, top in (("avant", ref), ("apres", root)):
        p = subprocess.run([sys.executable, "-m", "pytest", "-q", "-rs", "../engine/tests/test_index_perf.py"], cwd=top / "api",
                           capture_output=True, text=True, check=False)
        m = re.search(r"extrapolation \(x144\)=([\d.]+)s; \d+ queries median=[\d.]+ms p95=([\d.]+)ms", p.stdout)
        out[label].append([float(x) for x in m.groups()] if m else None)
subprocess.run(["git", "worktree", "remove", "--force", str(ref)], check=True, cwd=root)
rev = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
(Path(os.environ["RESULT_DIR"]) / f"{name}.json").write_text(json.dumps(
    {"nom": name, "avant": base, "apres": rev, "coeurs": os.cpu_count(), "colonnes": ["ingestion 30 jours estimée (s)", "p95 (ms)"], "mesures": out}, indent=1))
print(name)
