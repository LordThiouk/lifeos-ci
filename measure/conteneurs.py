"""Exécute le même binaire du dépôt cible dans plusieurs images de conteneurs et compare les sorties octet pour octet.

conteneurs.py <nom> <image> <image>...
Signal, découpage et commande sont ceux du test officiel de déterminisme (1 000 fenêtres). Pour ne pas dépendre
des seuls condensés par fenêtre, chaque fenêtre est aussi extraite à part (sortie complète) et mise dans un index.
Seuls des comptes et des condensés sortent.
"""
import hashlib, json, os, shutil, subprocess, sys
from pathlib import Path

root = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
sys.path.insert(0, str(root / "engine/tests"))
from conftest import SR, content, write_wav  # noqa: E402

name, *images = sys.argv[1:]
assert len(set(images)) >= 2
N, WIN = 1000, 1.8
sh = lambda *a: subprocess.run(a, check=True, capture_output=True, text=True).stdout
digest = lambda b: hashlib.sha256(b).hexdigest()
sh("cargo", "build", "--release", "--locked", "--bin", "antenly", "--manifest-path", str(root / "engine/Cargo.toml"))
binary = root / "engine/target/release/antenly"
work = Path(os.environ["RESULT_DIR"]).parent / "conteneurs"
shutil.rmtree(work, ignore_errors=True)
(work / "in/w").mkdir(parents=True)
shutil.copy(binary, work / "in/antenly")
pcm = content(11, N * WIN)
write_wav(work / "in/flux.wav", pcm)
step = round(WIN * SR)
for i in range(N):
    write_wav(work / f"in/w/{i:04d}.wav", pcm[i * step:(i + 1) * step])
CMD = """set -eu
/in/antenly --fingerprint-windows /in/flux.wav --window-s 1.8 > /out/fenetres
for f in /in/w/*; do /in/antenly --fingerprint "$f"; done > /out/completes
/in/antenly --build-index /out/index /in/w/* > /dev/null
sha256sum /in/antenly | cut -c1-64 > /out/binaire
. /etc/os-release; echo "$PRETTY_NAME" > /out/systeme
for l in /lib/x86_64-linux-gnu/libm.so.6 /lib64/libm.so.6; do [ -e "$l" ] && sha256sum "$l" | cut -c1-64 > /out/libm && break; done
(ldd --version 2>&1 || true) | head -1 > /out/libc
"""
rows, outs = [], []
for k, image in enumerate(images):
    o = work / f"out{k}"
    o.mkdir()
    sh("docker", "pull", "-q", image)
    sh("docker", "run", "--rm", "--network", "none", "-v", f"{work / 'in'}:/in:ro", "-v", f"{o}:/out", image, "sh", "-c", CMD)
    r = {f: (o / f).read_bytes() for f in ("fenetres", "completes", "index")}
    t = lambda f: (o / f).read_text().strip()
    data = json.loads(r["fenetres"])
    rows.append({"image": image, "id_image": json.loads(sh("docker", "image", "inspect", image))[0]["Id"][:19], "systeme": t("systeme"), "libc": t("libc").split()[-1],
                 "sha256_libm": t("libm"), "sha256_binaire": t("binaire"), "fenetres": data["count"], "condenses_distincts": len({w["digest"] for w in data["windows"]}),
                 "sorties": {f: {"octets": len(b), "sha256": digest(b)} for f, b in r.items()}})
    outs.append(([w["digest"] for w in data["windows"]], r))
ecarts = {f"{images[0]} / {images[k]}": {
    "fenetres_differentes": sum(a != b for a, b in zip(outs[0][0], outs[k][0], strict=True)),
    "premieres": [i for i, (a, b) in enumerate(zip(outs[0][0], outs[k][0])) if a != b][:20],
    "sorties_identiques": {f: outs[0][1][f] == outs[k][1][f] for f in outs[0][1]}} for k in range(1, len(images))}
ok = all(all(e["sorties_identiques"].values()) and not e["fenetres_differentes"] for e in ecarts.values()) and all(r["fenetres"] == N for r in rows) \
    and len({r["sha256_binaire"] for r in rows}) == 1
body = {"nom": name, "commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip(), "rustc": sh("rustc", "--version").strip(),
        "libm_distinctes": len({r["sha256_libm"] for r in rows}), "conteneurs": rows, "ecarts": ecarts, "identiques": ok}
(Path(os.environ["RESULT_DIR"]) / f"{name}.json").write_text(json.dumps(body, ensure_ascii=False, indent=1))
print(name, ok)
sys.exit(0 if ok else 1)
