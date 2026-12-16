#!/usr/bin/env bash
# Fige un dépôt git en bare root-safe (sans replace, sans config/attributes cibles).
#
#   freeze-git.sh create --src <workdir> --dest <bare> [--ref HEAD]
#   freeze-git.sh archive --git-dir <bare> --treeish <sha>
#   freeze-git.sh show --git-dir <bare> --object <treeish:path>
#   freeze-git.sh cat-file-e --git-dir <bare> --object <treeish:path>
#
# create : bundle depuis --src avec --no-replace-objects + config neutre, puis
#          clone --bare du bundle (jamais de lecture de .git/config / info/attributes
#          de la cible après coup). archive/show/cat-file-e : idem, GIT_DIR=bare.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

# Git neutre : pas de replace, pas de config user/système, hooks off.
g() {
  env -i \
    PATH="${PATH:-/usr/bin:/bin}" \
    HOME=/nonexistent \
    GIT_CONFIG_GLOBAL=/dev/null \
    GIT_CONFIG_NOSYSTEM=1 \
    GIT_TERMINAL_PROMPT=0 \
    git -c core.hooksPath=/dev/null -c core.fsmonitor=false \
        -c advice.detachedHead=false -c init.defaultBranch=frozen \
        --no-replace-objects "$@"
}

cmd_create() {
  local src="" dest="" ref=HEAD
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --src) [ "$#" -ge 2 ] || die "--src sans valeur"; src=$2; shift 2 ;;
      --dest) [ "$#" -ge 2 ] || die "--dest sans valeur"; dest=$2; shift 2 ;;
      --ref) [ "$#" -ge 2 ] || die "--ref sans valeur"; ref=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "create : option inconnue : $1" ;;
    esac
  done
  [ -n "$src" ] && [ -d "$src" ] || die "create : --src introuvable"
  [ -n "$dest" ] || die "create : --dest requis"
  case "$dest" in
    /*) ;;
    *) die "create : --dest doit être absolu" ;;
  esac
  # SHA résolu sans replace.
  local sha
  sha=$(g -C "$src" rev-parse --verify "$ref^{commit}")
  [[ "$sha" =~ ^[a-f0-9]{40,64}$ ]] || die "create : ref invalide"

  local tmp
  tmp=$(mktemp -d)
  # shellcheck disable=SC2064
  trap 'rm -rf "${tmp:-}"' EXIT
  # Pack d'objets depuis le SHA (honore --no-replace-objects) : pas de clone
  # du worktree (qui recopierait replace/config/attributes).
  g init --bare "$tmp/bare" >/dev/null
  # pack-objects écrit le hash du pack sur stdout — le silencer.
  g -C "$src" rev-list --objects "$sha" \
    | g -C "$src" pack-objects -q "$tmp/bare/objects/pack/pack" >/dev/null
  # Ancre explicite : refs/heads/frozen = SHA figé.
  g --git-dir="$tmp/bare" update-ref refs/heads/frozen "$sha"
  g --git-dir="$tmp/bare" symbolic-ref HEAD refs/heads/frozen
  # Remplace dest atomiquement (appelant root peut chown après).
  rm -rf "$dest"
  mkdir -p "$(dirname "$dest")"
  mv "$tmp/bare" "$dest"
  trap - EXIT
  rm -rf "$tmp"
  printf '%s\n' "$sha"
}

cmd_archive() {
  local git_dir="" treeish=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --git-dir) [ "$#" -ge 2 ] || die "--git-dir sans valeur"; git_dir=$2; shift 2 ;;
      --treeish) [ "$#" -ge 2 ] || die "--treeish sans valeur"; treeish=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "archive : option inconnue : $1" ;;
    esac
  done
  [ -n "$git_dir" ] && [ -d "$git_dir" ] || die "archive : --git-dir introuvable"
  [ -n "$treeish" ] || die "archive : --treeish requis"
  # stdout = tar ; jamais de config cible.
  g --git-dir="$git_dir" archive --format=tar "$treeish"
}

cmd_show() {
  local git_dir="" object=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --git-dir) [ "$#" -ge 2 ] || die "--git-dir sans valeur"; git_dir=$2; shift 2 ;;
      --object) [ "$#" -ge 2 ] || die "--object sans valeur"; object=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "show : option inconnue : $1" ;;
    esac
  done
  [ -n "$git_dir" ] && [ -d "$git_dir" ] || die "show : --git-dir introuvable"
  [ -n "$object" ] || die "show : --object requis"
  g --git-dir="$git_dir" show "$object"
}

cmd_cat_file_e() {
  local git_dir="" object=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --git-dir) [ "$#" -ge 2 ] || die "--git-dir sans valeur"; git_dir=$2; shift 2 ;;
      --object) [ "$#" -ge 2 ] || die "--object sans valeur"; object=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "cat-file-e : option inconnue : $1" ;;
    esac
  done
  [ -n "$git_dir" ] && [ -d "$git_dir" ] || die "cat-file-e : --git-dir introuvable"
  [ -n "$object" ] || die "cat-file-e : --object requis"
  g --git-dir="$git_dir" cat-file -e "$object"
}

[ "$#" -ge 1 ] || usage
cmd=$1
shift
case "$cmd" in
  create) cmd_create "$@" ;;
  archive) cmd_archive "$@" ;;
  show) cmd_show "$@" ;;
  cat-file-e) cmd_cat_file_e "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd" ;;
esac
