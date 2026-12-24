"""Rejoue les contrôles de qualité du dépôt cible : codes de sortie et comptes seulement."""
import json, os, re, subprocess, sys, time
from pathlib import Path

root = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
py = str(root / "api/.venv/bin/python")
CHECKS = [
    ("cargo fmt", "engine", ["cargo", "fmt", "--all", "--", "--check"]),
    ("cargo clippy", "engine", ["cargo", "clippy", "--all-targets", "--", "-D", "warnings"]),
    ("cargo test", "engine", ["cargo", "test", "--all"]),
    ("ruff src", "api", [py, "-m", "ruff", "check", "src"]),
    ("ruff commande CI", "api", [py, "-m", "ruff", "check", ".", "../scripts/corpus/preannot"]),
    ("pytest moteur", "api", [py, "-m", "pytest", "-q", "../engine/tests"]),
    ("pytest api", "api", [py, "-m", "pytest", "-q"]),
]
out = []
for name, cwd, cmd in CHECKS:
    t = time.time()
    # La CI du dépôt lance cette suite sans audio ; un corpus partiel fausserait le contrôle de provenance.
    env = {k: v for k, v in os.environ.items() if k != "ANTENLY_CORPUS_AUDIO"}
    p = subprocess.run(cmd, cwd=root / cwd, capture_output=True, text=True, check=False, env=env)
    text = p.stdout + p.stderr
    out.append({
        "controle": name, "code": p.returncode, "secondes": round(time.time() - t),
        "comptes": re.findall(r"\b\d+ (?:passed|failed|skipped|errors?|ignored)\b|Found \d+ errors", text)[-8:],
        "fichiers": sorted({f"{Path(a).name} {b}" for a, b in re.findall(r"([\w/.-]+\.py):\d+:\d+: ([A-Z]+\d+)", text)})[:40],
        "echecs": sorted(set(re.findall(r"^(?:FAILED|ERROR) [\w/.-]*?(\w+\.py(?:::\w+)?)", text, re.M)))[:40],
        "durees": re.findall(r"wall=[\d.]+s", text)[-4:],
        "types": sorted(set(re.findall(r"\b[A-Z]\w*(?:Error|Exception)\b", text)))[:12] if p.returncode else [],
    })
versions = {c: subprocess.run([c, "--version"], capture_output=True, text=True, check=False).stdout.strip() for c in ("cargo", "rustc")}
body = {"nom": sys.argv[1], "commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip(), "versions": versions, "controles": out}
(Path(os.environ["RESULT_DIR"]) / f"{sys.argv[1]}.json").write_text(json.dumps(body, ensure_ascii=False, indent=1))
print(name, [c["code"] for c in out])
