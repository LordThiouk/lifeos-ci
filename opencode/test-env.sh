#!/usr/bin/env bash
# Environnement de test partagé entre le job relecteur (run) et le job raw-tests.
#
#   opencode/test-env.sh uv-install
#   opencode/test-env.sh ffmpeg-build <version> <sha256> <prefixe> <log>
#   opencode/test-env.sh ffmpeg-install <version> <prefixe>
#   opencode/test-env.sh bun-expose
#
# Toute divergence entre le relecteur et raw-tests fausse la comparaison des
# tests (un test sauté côté brut mais passé côté relecteur = environnement
# incomplet). Les deux jobs appellent donc ces mêmes commandes.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

read -r -a SUDO_CMD <<< "${RAW_ENV_SUDO:-sudo}"
apt_opts=(-o Acquire::http::Timeout=30 -o Acquire::Retries=2)

cmd_uv_install() {
  [ "$#" -eq 0 ] || die "uv-install : argument inattendu"
  : "${UV_VERSION:?UV_VERSION absent}"
  : "${UV_SHA256:?UV_SHA256 absent}"
  local f="$RUNNER_TEMP/uv.tgz" d="$RUNNER_TEMP/uv" v
  curl -sSfL -o "$f" \
    "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-x86_64-unknown-linux-gnu.tar.gz"
  echo "${UV_SHA256}  ${f}" | sha256sum -c - >/dev/null
  rm -rf "$d"; mkdir -p "$d"
  tar -xzf "$f" -C "$d" --strip-components=1
  # /usr/local/bin figure dans le PATH minimal de verify-raw-tests.sh et opencode.
  "${SUDO_CMD[@]}" install -o root -g root -m 0755 "$d/uv" /usr/local/bin/uv
  if [ -f "$d/uvx" ]; then
    "${SUDO_CMD[@]}" install -o root -g root -m 0755 "$d/uvx" /usr/local/bin/uvx
  fi
  v=$(/usr/local/bin/uv --version | awk '{print $2}')
  [ "$v" = "$UV_VERSION" ] || { echo "::error::uv $v au lieu de $UV_VERSION"; exit 1; }
  /usr/local/bin/uv --version
}

cmd_ffmpeg_build() {
  [ "$#" -eq 4 ] || die "ffmpeg-build : version sha prefixe log requis"
  local version=$1 sha=$2 prefix=$3 log=$4
  "${SUDO_CMD[@]}" apt-get "${apt_opts[@]}" update
  "${SUDO_CMD[@]}" apt-get "${apt_opts[@]}" install -y nasm pkg-config libgnutls28-dev zlib1g-dev \
    libxml2-dev libmp3lame-dev libopus-dev libvorbis-dev
  [ "${FFMPEG_CACHE_HIT:-}" != true ] || return 0
  local script_dir
  script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
  bash "$script_dir/ffmpeg-produit.sh" build "$version" "$sha" "$prefix" > "$log" 2>&1 \
    || { tail -40 "$log"; return 1; }
}

cmd_ffmpeg_install() {
  [ "$#" -eq 2 ] || die "ffmpeg-install : version prefixe requis"
  local version=$1 prefix=$2 got
  if [ -z "$version" ]; then
    "${SUDO_CMD[@]}" apt-get "${apt_opts[@]}" update \
      && "${SUDO_CMD[@]}" apt-get "${apt_opts[@]}" install -y ffmpeg
  else
    # /usr/local/bin : en tête du PATH de l'agent et des tests bruts.
    "${SUDO_CMD[@]}" install -o root -g root -m 0755 \
      "$prefix/bin/ffmpeg" "$prefix/bin/ffprobe" /usr/local/bin/
    hash -r
    got=$(ffmpeg -version | head -1)
    [[ "$got" == "ffmpeg version $version "* ]] \
      || { echo "::error::version installée inattendue : $got"; exit 1; }
  fi
  ffmpeg -version | head -1
}

cmd_bun_expose() {
  [ "$#" -eq 0 ] || die "bun-expose : argument inattendu"
  command -v bun >/dev/null || { echo "::error::bun absent après installation"; exit 1; }
  # L'étape opencode et verify-raw-tests tournent avec un PATH minimal :
  # le bun du tool cache n'y est pas visible, on l'installe dans /usr/local/bin.
  local bun_bin
  bun_bin=$(readlink -f "$(command -v bun)")
  "${SUDO_CMD[@]}" install -o root -g root -m 0755 "$bun_bin" /usr/local/bin/bun
  /usr/local/bin/bun --version
}

main() {
  local cmd=${1-}
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    uv-install) cmd_uv_install "$@" ;;
    ffmpeg-build) cmd_ffmpeg_build "$@" ;;
    ffmpeg-install) cmd_ffmpeg_install "$@" ;;
    bun-expose) cmd_bun_expose "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
