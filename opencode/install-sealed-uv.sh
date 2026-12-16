#!/usr/bin/env bash
# Installe uv à un chemin fixe, téléchargement vérifié par empreinte.
# Jamais via « command -v » ni ~/.local/bin (faux uv agent).
#
#   install-sealed-uv.sh --dest <dir> --version <X.Y.Z> --sha256 <hex>
#
# Télécharge github.com/astral-sh/uv releases (linux x86_64 gnu),
# vérifie SHA-256, installe <dest>/uv (0755). N'écrit pas GITHUB_ENV.
set -euo pipefail
PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }

dest="" version="" sha=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dest) [ "$#" -ge 2 ] || die "--dest sans valeur"; dest=$2; shift 2 ;;
    --version) [ "$#" -ge 2 ] || die "--version sans valeur"; version=$2; shift 2 ;;
    --sha256) [ "$#" -ge 2 ] || die "--sha256 sans valeur"; sha=$2; shift 2 ;;
    -h|--help)
      sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2
      exit 2
      ;;
    *) die "option inconnue : $1" ;;
  esac
done
[ -n "$dest" ] || die "--dest requis"
[ -n "$version" ] || die "--version requis"
[ -n "$sha" ] || die "--sha256 requis"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version invalide"
[[ "$sha" =~ ^[a-fA-F0-9]{64}$ ]] || die "sha256 invalide (64 hex)"

arch=x86_64-unknown-linux-gnu
url="https://github.com/astral-sh/uv/releases/download/${version}/uv-${arch}.tar.gz"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -sSfL -o "$tmp/uv.tgz" "$url"
echo "${sha}  $tmp/uv.tgz" | sha256sum -c - >/dev/null
tar -xzf "$tmp/uv.tgz" -C "$tmp"
src="$tmp/uv-${arch}/uv"
[ -x "$src" ] || die "binaire uv absent dans l'archive"
mkdir -p "$dest"
# Jamais « command -v uv » : le binaire vient uniquement de l'archive vérifiée.
if [ -x /usr/bin/install ]; then
  /usr/bin/install -m 0755 "$src" "$dest/uv"
else
  cp -f "$src" "$dest/uv"
  chmod 0755 "$dest/uv"
fi
[ -x "$dest/uv" ] || die "install uv échouée"
"$dest/uv" --version >/dev/null
printf '%s\n' "$dest/uv"
