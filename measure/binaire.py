"""Compile plusieurs commits du dépôt cible au même chemin et compare le binaire octet pour octet.

binaire.py <nom> <commit de référence>...   le commit courant est comparé à chacun.
"""
import hashlib, json, os, re, shutil, subprocess, sys
from pathlib import Path

root = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
name, *refs = sys.argv[1:]
git = lambda *a: subprocess.check_output(["git", *a], cwd=root, text=True).strip()
head = git("rev-parse", "HEAD")
side = Path(os.environ["RESULT_DIR"]).parent / "binaire"
rows = []
for c in [*refs, head]:
    shutil.rmtree(side, ignore_errors=True)
    side.mkdir()
    tar = subprocess.Popen(["git", "archive", c, "engine"], cwd=root, stdout=subprocess.PIPE)
    subprocess.run(["tar", "-x", "-C", str(side)], stdin=tar.stdout, check=True)
    subprocess.run(["cargo", "build", "--release", "--locked", "--bin", "antenly"], cwd=side / "engine", check=True, capture_output=True)
    b = (side / "engine/target/release/antenly").read_bytes()
    rows.append({"commit": c, "sha256": hashlib.sha256(b).hexdigest(), "octets": len(b)})
diff = [l for l in git("diff", refs[0], head, "--", "engine").splitlines() if re.match(r"[-+](?![-+]{2} )", l)]
body = {"nom": name, "commit": head, "rustc": subprocess.check_output(["rustc", "--version"], text=True).strip(), "binaires": rows,
        "identiques": len({r["sha256"] for r in rows}) == 1,
        "lignes_changees": len(diff), "lignes_hors_commentaire": sum(not re.match(r"[-+]\s*//", l) for l in diff)}
(Path(os.environ["RESULT_DIR"]) / f"{name}.json").write_text(json.dumps(body, ensure_ascii=False, indent=1))
print(name, body["identiques"])
sys.exit(0 if body["identiques"] and not body["lignes_hors_commentaire"] else 1)
