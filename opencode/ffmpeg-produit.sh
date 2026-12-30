#!/usr/bin/env bash
# ffmpeg de test = version déclarée par le produit cible.
#
#   opencode/ffmpeg-produit.sh declared <dépôt>
#       « VERSION SHA256 » si un Dockerfile* de la cible déclare ARG FFMPEG_VERSION,
#       rien sinon. Déclaration incomplète ou contradictoire : code 1 (fail-closed).
#   opencode/ffmpeg-produit.sh build <VERSION> <SHA256> <prefix>
#       Compile cette version depuis l'archive officielle (SHA-256 vérifié). Build
#       complet : le ffmpeg réduit de l'image produit ne sait pas fabriquer les
#       fixtures (lavfi, encodeurs). Même version, pas les mêmes options.
set -euo pipefail

die() { printf 'ffmpeg-produit : %s\n' "$*" >&2; exit 1; }

declared() {
  local dir=$1 f v s found="" n
  [ -d "$dir" ] || die "dépôt introuvable"
  while IFS= read -r f; do
    v=$(sed -nE 's/^ARG[[:space:]]+FFMPEG_VERSION=["'\'']?([^"'\''[:space:]]+).*/\1/p' "$f")
    [ -n "$v" ] || continue
    s=$(sed -nE 's/^ARG[[:space:]]+FFMPEG_SHA256=["'\'']?([^"'\''[:space:]]+).*/\1/p' "$f")
    [[ "$v" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || die "version de ffmpeg invalide dans un Dockerfile"
    [[ "$s" =~ ^[0-9a-f]{64}$ ]] || die "FFMPEG_SHA256 absent ou invalide dans un Dockerfile"
    found+="$v $s"$'\n'
  done < <(find "$dir" \( -type d \( -name .git -o -name node_modules -o -name .venv \) -prune \) \
             -o \( -type f -name 'Dockerfile*' -print \) | sort)
  [ -n "$found" ] || return 0
  n=$(printf '%s' "$found" | sort -u | wc -l)
  [ "$n" -eq 1 ] || die "plusieurs versions de ffmpeg déclarées"
  printf '%s' "$found" | head -1
}

build() {
  local v=$1 s=$2 prefix=$3 w
  [[ "$v" =~ ^[0-9]+(\.[0-9]+){1,2}$ && "$s" =~ ^[0-9a-f]{64}$ ]] || die "arguments invalides"
  w=$(mktemp -d)
  curl -fsSL --retry 3 --max-time 300 -o "$w/ffmpeg.tar.xz" "https://ffmpeg.org/releases/ffmpeg-$v.tar.xz"
  echo "$s  $w/ffmpeg.tar.xz" | sha256sum -c --quiet
  tar -xJf "$w/ffmpeg.tar.xz" -C "$w"
  cd "$w/ffmpeg-$v"
  # --disable-autodetect : seules les bibliothèques citées sont liées (binaire reproductible).
  ./configure --prefix="$prefix" --disable-doc --disable-debug --disable-ffplay --disable-autodetect \
    --enable-zlib --enable-gnutls --enable-libxml2 --enable-libmp3lame --enable-libopus --enable-libvorbis
  make -j"$(nproc)"
  make install
  rm -rf "$w"
}

case "${1:-}" in
  declared) [ "$#" -eq 2 ] || die "usage : declared <dépôt>"; declared "$2" ;;
  build) [ "$#" -eq 4 ] || die "usage : build <VERSION> <SHA256> <prefix>"; build "$2" "$3" "$4" ;;
  *) die "usage : declared | build" ;;
esac
