#!/usr/bin/env bash
# Rend Rust visible dans le PATH minimal (/usr/local/bin:/usr/bin:/bin) des agents
# et de verify-raw-tests.sh. Les runners l'installent dans le HOME du runner, que
# ces environnements ne voient pas : les tests Rust y sont alors sautés, et la
# porte « sortie brute des tests » bloque sans rapport avec le code.
#
#   opencode/expose-rust.sh needed <dépôt>      « true » si un Cargo.toml existe
#   opencode/expose-rust.sh install             copie root-owned + liens
#
# La toolchain est copiée hors de portée de l'agent (comme uv et gitleaks), pas
# liée vers le HOME du runner, qu'il pourrait modifier.
#
# Surcharges (tests) : RUST_DEST, RUST_LINKS, SUDO, RUSTUP_BIN.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }

cmd_needed() {
  [ "$#" -eq 1 ] && [ -d "$1" ] || die "needed : dossier requis"
  local found
  found=$(find "$1" \
    \( -type d \( -name .git -o -name .venv -o -name node_modules \) -prune \) -o \
    \( -type f -name Cargo.toml -print -quit \) 2>/dev/null || true)
  if [ -n "$found" ]; then echo true; else echo false; fi
}

cmd_install() {
  local dest=${RUST_DEST:-/opt/fullrun-rust} links=${RUST_LINKS:-/usr/local/bin}
  local rustup=${RUSTUP_BIN:-} root b
  local -a sudo_cmd=()
  read -r -a sudo_cmd <<< "${SUDO-sudo}"
  [ -n "$rustup" ] || rustup=$(command -v rustup || true)
  [ -n "$rustup" ] || rustup="$HOME/.cargo/bin/rustup"
  [ -x "$rustup" ] || die "rustup absent du runner"
  # …/toolchains/<nom>/bin/cargo → racine de la toolchain active.
  b=$("$rustup" which cargo) || die "aucune toolchain Rust active"
  root=$(cd "$(dirname "$b")/.." && pwd -P)
  [ -x "$root/bin/rustc" ] || die "rustc absent de la toolchain"
  # Sans rustdoc, « cargo test » échoue sur les doctests.
  [ -x "$root/bin/rustdoc" ] || die "rustdoc absent de la toolchain"
  "${sudo_cmd[@]}" rm -rf "$dest"
  "${sudo_cmd[@]}" mkdir -p "$dest" "$links"
  "${sudo_cmd[@]}" cp -a "$root/bin" "$root/lib" "$dest/"
  [ "${#sudo_cmd[@]}" -eq 0 ] || "${sudo_cmd[@]}" chown -R root:root "$dest"
  "${sudo_cmd[@]}" chmod -R go-w "$dest"
  for b in cargo rustc rustdoc rustfmt cargo-fmt cargo-clippy clippy-driver; do
    [ -x "$dest/bin/$b" ] || continue
    "${sudo_cmd[@]}" ln -sfn "$dest/bin/$b" "$links/$b"
  done
  # Preuve dans l'environnement réduit, HOME vide compris.
  env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent cargo --version
  env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent rustc --version
  env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent rustdoc --version
}

case "${1-}" in
  needed) shift; cmd_needed "$@" ;;
  install) shift; cmd_install "$@" ;;
  *) die "commande inconnue : ${1-}" ;;
esac
