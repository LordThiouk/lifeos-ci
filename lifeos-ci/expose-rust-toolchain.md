# lifeos-ci : exposer Rust aux agents et à la porte des tests bruts (2026-12-24)

Dépôt lifeos-ci, branche `fix/expose-rust-toolchain`, tête attendue `0534a666a74b4a3f489ed3857047fddce933e88b`.
Une seule action : depuis la racine du dépôt cible, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "b23aeb944542d68b069929e460fd7926cf2d009915e470f5d50f53122af8d4ee  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : modifier un autre fichier, réécrire l'historique, pousser, merger, afficher un secret. Si la commande s'arrête, ne
corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par
`SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=0534a666a74b4a3f489ed3857047fddce933e88b
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = 94b94ff342eed497082079228a874b24f43bd63b81ca9fac0e20ce50e0e418b9 ] || stop "correctif altéré"
git apply --index --check "$P" || stop "correctif inapplicable"
git apply --index "$P"
[ "$(git diff --cached --name-only | sort | tr '\n' ' ')" = ".github/workflows/_agent-run.yml opencode/expose-rust.sh opencode/tests/expose-rust-test.sh opencode/tests/run-all.sh " ] || stop "fichier inattendu"
bash opencode/tests/expose-rust-test.sh
bash opencode/tests/verify-workflow-test.sh | tail -1
bash opencode/tests/verify-raw-tests-test.sh | tail -1
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "fix(ci): exposer Rust aux agents et à la porte des tests bruts

Rust vit dans le HOME du runner, invisible du PATH minimal : les tests d'un
projet Cargo étaient sautés et la porte bloquait sans rapport avec le code.
Copie root-owned hors de portée de l'agent, seulement si la cible a un Cargo.toml."
git show --stat --format='%H %an %s' HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif

#PATCH-DEBUT#
diff --git a/.github/workflows/_agent-run.yml b/.github/workflows/_agent-run.yml
index 7f2b256..573af8d 100644
--- a/.github/workflows/_agent-run.yml
+++ b/.github/workflows/_agent-run.yml
@@ -778,6 +778,16 @@ jobs:
           [ "$v" = "$UV_VERSION" ] || { echo "::error::uv $v au lieu de $UV_VERSION"; exit 1; }
           /usr/local/bin/uv --version
 
+      # Même principe que uv : Rust vit dans le HOME du runner, invisible du PATH minimal
+      # des agents et de verify-raw-tests.sh. Copie root-owned, hors de portée de l'agent.
+      - name: Exposer Rust (Cargo générique)
+        run: |
+          set -euo pipefail
+          used=$(bash "$TOOLS_DIR/opencode/expose-rust.sh" needed target)
+          echo "Rust requis par la cible : $used"
+          [ "$used" = true ] || exit 0
+          bash "$TOOLS_DIR/opencode/expose-rust.sh" install
+
       # Corpus HF privé (hf_corpus + corpus_repo) : téléchargé AVANT opencode, dans $RUNNER_TEMP.
       # Le jeton ne vit que dans l'environnement de cette étape (jamais dans GITHUB_ENV, jamais
       # dans un fichier, jamais dans l'environnement de l'agent sauf expose_hf_token). Les logs
diff --git a/opencode/expose-rust.sh b/opencode/expose-rust.sh
new file mode 100755
index 0000000..e54a1d0
--- /dev/null
+++ b/opencode/expose-rust.sh
@@ -0,0 +1,58 @@
+#!/usr/bin/env bash
+# Rend Rust visible dans le PATH minimal (/usr/local/bin:/usr/bin:/bin) des agents
+# et de verify-raw-tests.sh. Les runners l'installent dans le HOME du runner, que
+# ces environnements ne voient pas : les tests Rust y sont alors sautés, et la
+# porte « sortie brute des tests » bloque sans rapport avec le code.
+#
+#   opencode/expose-rust.sh needed <dépôt>      « true » si un Cargo.toml existe
+#   opencode/expose-rust.sh install             copie root-owned + liens
+#
+# La toolchain est copiée hors de portée de l'agent (comme uv et gitleaks), pas
+# liée vers le HOME du runner, qu'il pourrait modifier.
+#
+# Surcharges (tests) : RUST_DEST, RUST_LINKS, SUDO, RUSTUP_BIN.
+set -euo pipefail
+
+PROG=${0##*/}
+die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
+
+cmd_needed() {
+  [ "$#" -eq 1 ] && [ -d "$1" ] || die "needed : dossier requis"
+  local found
+  found=$(find "$1" \
+    \( -type d \( -name .git -o -name .venv -o -name node_modules \) -prune \) -o \
+    \( -type f -name Cargo.toml -print -quit \) 2>/dev/null || true)
+  if [ -n "$found" ]; then echo true; else echo false; fi
+}
+
+cmd_install() {
+  local dest=${RUST_DEST:-/opt/fullrun-rust} links=${RUST_LINKS:-/usr/local/bin}
+  local rustup=${RUSTUP_BIN:-} root b
+  local -a sudo_cmd=()
+  read -r -a sudo_cmd <<< "${SUDO-sudo}"
+  [ -n "$rustup" ] || rustup=$(command -v rustup || true)
+  [ -n "$rustup" ] || rustup="$HOME/.cargo/bin/rustup"
+  [ -x "$rustup" ] || die "rustup absent du runner"
+  # …/toolchains/<nom>/bin/cargo → racine de la toolchain active.
+  b=$("$rustup" which cargo) || die "aucune toolchain Rust active"
+  root=$(cd "$(dirname "$b")/.." && pwd -P)
+  [ -x "$root/bin/rustc" ] || die "rustc absent de la toolchain"
+  "${sudo_cmd[@]}" rm -rf "$dest"
+  "${sudo_cmd[@]}" mkdir -p "$dest" "$links"
+  "${sudo_cmd[@]}" cp -a "$root/bin" "$root/lib" "$dest/"
+  [ "${#sudo_cmd[@]}" -eq 0 ] || "${sudo_cmd[@]}" chown -R root:root "$dest"
+  "${sudo_cmd[@]}" chmod -R go-w "$dest"
+  for b in cargo rustc rustfmt cargo-fmt cargo-clippy clippy-driver; do
+    [ -x "$dest/bin/$b" ] || continue
+    "${sudo_cmd[@]}" ln -sfn "$dest/bin/$b" "$links/$b"
+  done
+  # Preuve dans l'environnement réduit, HOME vide compris.
+  env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent cargo --version
+  env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent rustc --version
+}
+
+case "${1-}" in
+  needed) shift; cmd_needed "$@" ;;
+  install) shift; cmd_install "$@" ;;
+  *) die "commande inconnue : ${1-}" ;;
+esac
diff --git a/opencode/tests/expose-rust-test.sh b/opencode/tests/expose-rust-test.sh
new file mode 100755
index 0000000..e9bef1a
--- /dev/null
+++ b/opencode/tests/expose-rust-test.sh
@@ -0,0 +1,53 @@
+#!/usr/bin/env bash
+# Tests de opencode/expose-rust.sh : détection, copie isolée, PATH minimal, câblage.
+set -euo pipefail
+here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
+script="$here/../expose-rust.sh"
+wf="$here/../../.github/workflows/_agent-run.yml"
+ok() { printf 'ok - %s\n' "$1"; }
+ko() { printf 'ko - %s\n' "$1" >&2; exit 1; }
+tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
+
+# --- 1. détection -----------------------------------------------------------
+mkdir -p "$tmp/rs/sub" "$tmp/py" "$tmp/nm/node_modules/x"
+: > "$tmp/rs/sub/Cargo.toml"; : > "$tmp/py/pyproject.toml"; : > "$tmp/nm/node_modules/x/Cargo.toml"
+[ "$(bash "$script" needed "$tmp/rs")" = true ] || ko "Cargo.toml en sous-dossier non détecté"
+[ "$(bash "$script" needed "$tmp/py")" = false ] || ko "dépôt sans Rust détecté à tort"
+[ "$(bash "$script" needed "$tmp/nm")" = false ] || ko "node_modules pris en compte"
+if bash "$script" needed "$tmp/absent" >/dev/null 2>&1; then ko "dossier absent accepté"; fi
+ok "détection d'un projet Rust"
+
+# --- 2. installation avec une fausse toolchain ------------------------------
+tc="$tmp/home/.rustup/toolchains/t"; mkdir -p "$tc/bin" "$tc/lib"
+for b in cargo rustc rustfmt; do
+  printf '#!/bin/sh\necho "%s 1.0 (test)"\n' "$b" > "$tc/bin/$b"; chmod 0777 "$tc/bin/$b"
+done
+printf '#!/bin/sh\necho "%s/bin/cargo"\n' "$tc" > "$tmp/rustup"; chmod +x "$tmp/rustup"
+out=$(SUDO='' RUSTUP_BIN="$tmp/rustup" RUST_DEST="$tmp/opt" RUST_LINKS="$tmp/links" bash "$script" install)
+grep -q 'cargo 1.0' <<< "$out" || ko "cargo invisible du PATH minimal : $out"
+grep -q 'rustc 1.0' <<< "$out" || ko "rustc invisible du PATH minimal : $out"
+[ "$(readlink "$tmp/links/cargo")" = "$tmp/opt/bin/cargo" ] || ko "lien hors de la copie isolée"
+[ -z "$(find "$tmp/opt" -type f -perm /022)" ] || ko "copie modifiable par un autre compte"
+[ ! -e "$tmp/links/cargo-clippy" ] || ko "lien créé vers un outil absent"
+ok "copie isolée, liens et PATH minimal"
+
+if SUDO='' RUSTUP_BIN="$tmp/absent" RUST_DEST="$tmp/o2" RUST_LINKS="$tmp/l2" bash "$script" install >/dev/null 2>&1; then
+  ko "rustup absent accepté en silence"
+fi
+ok "échec clair sans rustup"
+
+# --- 3. câblage : après le checkout de la cible, avant l'agent --------------
+python3 - "$wf" <<'PY' || ko "workflow : étape Rust absente ou mal placée"
+import sys
+import yaml
+
+steps = [s for j in yaml.safe_load(open(sys.argv[1]))["jobs"].values() for s in j.get("steps", [])]
+names = [s.get("name", "") for s in steps]
+rust = names.index("Exposer Rust (Cargo générique)")
+agent = next(i for i, n in enumerate(names) if n.startswith("Exécuter opencode"))
+raw = next(i for i, n in enumerate(names) if n.startswith("Tests bruts (verify"))
+uv = names.index("Détecter uv (cible/verify)")
+assert uv < rust < agent < raw
+assert "expose-rust.sh" in steps[rust]["run"] and "$TOOLS_DIR" in steps[rust]["run"]
+PY
+ok "étape câblée avant l'agent et la porte des tests bruts"
diff --git a/opencode/tests/run-all.sh b/opencode/tests/run-all.sh
index c839c33..faf6086 100755
--- a/opencode/tests/run-all.sh
+++ b/opencode/tests/run-all.sh
@@ -53,6 +53,7 @@ TESTS=(
   verify-verdict-test.sh
   verify-status-gate-test.sh
   verify-raw-tests-test.sh
+  expose-rust-test.sh
   verify-mech-checks-test.sh
   verify-workflow-test.sh
   reject-cache-hit-test.sh
#PATCH-FIN#
