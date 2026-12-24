#!/usr/bin/env bash
# Tests de opencode/expose-rust.sh : détection, copie isolée, PATH minimal, câblage.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../expose-rust.sh"
wf="$here/../../.github/workflows/_agent-run.yml"
ok() { printf 'ok - %s\n' "$1"; }
ko() { printf 'ko - %s\n' "$1" >&2; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# --- 1. détection -----------------------------------------------------------
mkdir -p "$tmp/rs/sub" "$tmp/py" "$tmp/nm/node_modules/x"
: > "$tmp/rs/sub/Cargo.toml"; : > "$tmp/py/pyproject.toml"; : > "$tmp/nm/node_modules/x/Cargo.toml"
[ "$(bash "$script" needed "$tmp/rs")" = true ] || ko "Cargo.toml en sous-dossier non détecté"
[ "$(bash "$script" needed "$tmp/py")" = false ] || ko "dépôt sans Rust détecté à tort"
[ "$(bash "$script" needed "$tmp/nm")" = false ] || ko "node_modules pris en compte"
if bash "$script" needed "$tmp/absent" >/dev/null 2>&1; then ko "dossier absent accepté"; fi
ok "détection d'un projet Rust"

# --- 2. installation avec une fausse toolchain ------------------------------
tc="$tmp/home/.rustup/toolchains/t"; mkdir -p "$tc/bin" "$tc/lib"
for b in cargo rustc rustdoc rustfmt; do
  printf '#!/bin/sh\necho "%s 1.0 (test)"\n' "$b" > "$tc/bin/$b"; chmod 0777 "$tc/bin/$b"
done
printf '#!/bin/sh\necho "%s/bin/cargo"\n' "$tc" > "$tmp/rustup"; chmod +x "$tmp/rustup"
out=$(SUDO='' RUSTUP_BIN="$tmp/rustup" RUST_DEST="$tmp/opt" RUST_LINKS="$tmp/links" bash "$script" install)
grep -q 'cargo 1.0' <<< "$out" || ko "cargo invisible du PATH minimal : $out"
grep -q 'rustc 1.0' <<< "$out" || ko "rustc invisible du PATH minimal : $out"
grep -q 'rustdoc 1.0' <<< "$out" || ko "rustdoc invisible du PATH minimal : $out"
[ "$(readlink "$tmp/links/cargo")" = "$tmp/opt/bin/cargo" ] || ko "lien hors de la copie isolée"
[ -z "$(find "$tmp/opt" -type f -perm /022)" ] || ko "copie modifiable par un autre compte"
[ ! -e "$tmp/links/cargo-clippy" ] || ko "lien créé vers un outil absent"
ok "copie isolée, liens et PATH minimal"

if SUDO='' RUSTUP_BIN="$tmp/absent" RUST_DEST="$tmp/o2" RUST_LINKS="$tmp/l2" bash "$script" install >/dev/null 2>&1; then
  ko "rustup absent accepté en silence"
fi
ok "échec clair sans rustup"

# --- 3. câblage : après le checkout de la cible, avant l'agent --------------
python3 - "$wf" <<'PY' || ko "workflow : étape Rust absente ou mal placée"
import sys
import yaml

steps = [s for j in yaml.safe_load(open(sys.argv[1]))["jobs"].values() for s in j.get("steps", [])]
names = [s.get("name", "") for s in steps]
rust = names.index("Exposer Rust (Cargo générique)")
agent = next(i for i, n in enumerate(names) if n.startswith("Exécuter opencode"))
raw = next(i for i, n in enumerate(names) if n.startswith("Tests bruts (verify"))
uv = names.index("Détecter uv (cible/verify)")
assert uv < rust < agent < raw
assert "expose-rust.sh" in steps[rust]["run"] and "$TOOLS_DIR" in steps[rust]["run"]
PY
ok "étape câblée avant l'agent et la porte des tests bruts"
