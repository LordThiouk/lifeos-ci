#!/usr/bin/env bash
# Graphe d'overlap fichiers entre features ISA (lot B).
#
#   opencode/feature-overlap.sh pairs --isa I [--features F1,F2]
#     → lignes A<TAB>B pour chaque paire qui partage ≥1 fichier
#
#   opencode/feature-overlap.sh waves --isa I [--features F1,F2] [--json]
#     → vagues : features disjointes dans la même vague (// OK) ;
#       overlap → vague suivante (sérialisation). Ordre stable.
#
#   opencode/feature-overlap.sh files --isa I --feature F
#     → chemins de la feature (délègue isa-features.sh)
#
# Aucune écriture dépôt. Aucun réseau.
# shellcheck disable=SC2015  # garde [a] && [b] || die (idiome dépôt)
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

json_escape() {
  local s=${1-}
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  s=${s//$'\r'/\\r}
  s=${s//$'\t'/\\t}
  printf '%s' "$s"
}

normalize_feature_token() {
  local f=${1-}
  f=${f^^}
  f=${f//[[:space:]]/}
  printf '%s' "$f" | grep -Eq '^F[0-9]+(\.[0-9]+)?(\+F[0-9]+(\.[0-9]+)?)*$' \
    || die "feature invalide : $1"
  printf '%s\n' "$f"
}

parse_features_arg() {
  local raw=${1-}
  raw=${raw//,/ }
  local t
  for t in $raw; do
    [ -n "$t" ] || continue
    normalize_feature_token "$t"
  done
}

resolve_features() {
  local isa=$1 features_arg=${2-}
  if [ -n "$features_arg" ]; then
    parse_features_arg "$features_arg"
    return 0
  fi
  "$HERE/isa-features.sh" list "$isa" --json | jq -r '.features[].id'
}

feature_files_set() {
  local isa=$1 feature=$2
  "$HERE/isa-features.sh" files "$isa" --feature "$feature" 2>/dev/null || true
}

# Retourne 0 si A et B partagent un chemin non vide.
features_overlap() {
  local isa=$1 a=$2 b=$3
  local fa fb
  fa=$(feature_files_set "$isa" "$a")
  fb=$(feature_files_set "$isa" "$b")
  [ -n "$fa" ] && [ -n "$fb" ] || return 1
  # Intersection stricte (fichiers de A ∩ B).
  local tmpa tmpb
  tmpa=$(mktemp)
  tmpb=$(mktemp)
  printf '%s\n' "$fa" | awk 'NF' | sort -u > "$tmpa"
  printf '%s\n' "$fb" | awk 'NF' | sort -u > "$tmpb"
  local rc=1
  if [ -n "$(comm -12 "$tmpa" "$tmpb")" ]; then
    rc=0
  fi
  rm -f "$tmpa" "$tmpb"
  return "$rc"
}

cmd_files() {
  local isa="" feature=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      *) die "files : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -n "$feature" ] || die "files : --isa et --feature requis"
  feature=$(normalize_feature_token "$feature")
  feature_files_set "$isa" "$feature"
}

cmd_pairs() {
  local isa="" features_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      *) die "pairs : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] || die "pairs : --isa requis"
  [ -f "$isa" ] || die "ISA introuvable : $isa"

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    feats+=("$f")
  done < <(resolve_features "$isa" "$features_arg")
  [ "${#feats[@]}" -gt 0 ] || die "pairs : aucune feature"

  local i j
  for ((i = 0; i < ${#feats[@]}; i++)); do
    for ((j = i + 1; j < ${#feats[@]}; j++)); do
      if features_overlap "$isa" "${feats[i]}" "${feats[j]}"; then
        printf '%s\t%s\n' "${feats[i]}" "${feats[j]}"
      fi
    done
  done
}

# Coloration gloutonne stable : chaque feature va dans la 1ʳᵉ vague
# sans voisin (overlap) déjà présent.
cmd_waves() {
  local isa="" features_arg="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "waves : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] || die "waves : --isa requis"
  [ -f "$isa" ] || die "ISA introuvable : $isa"
  command -v jq >/dev/null 2>&1 || die "jq requis"

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    feats+=("$f")
  done < <(resolve_features "$isa" "$features_arg")
  [ "${#feats[@]}" -gt 0 ] || die "waves : aucune feature"

  # overlapping[i]=liste d'indices j>i qui overlap (et symétrie via scan)
  local n=${#feats[@]}
  local -a wave_of=()
  local i j w ok
  for ((i = 0; i < n; i++)); do
    wave_of[i]=-1
  done

  for ((i = 0; i < n; i++)); do
    w=0
    while true; do
      ok=1
      for ((j = 0; j < i; j++)); do
        [ "${wave_of[j]}" -eq "$w" ] || continue
        if features_overlap "$isa" "${feats[i]}" "${feats[j]}"; then
          ok=0
          break
        fi
      done
      if [ "$ok" -eq 1 ]; then
        wave_of[i]=$w
        break
      fi
      w=$((w + 1))
      [ "$w" -lt 64 ] || die "waves : trop de vagues (graphe pathologique)"
    done
  done

  local max_w=0
  for ((i = 0; i < n; i++)); do
    [ "${wave_of[i]}" -gt "$max_w" ] && max_w=${wave_of[i]}
  done

  if [ "$json" -eq 1 ]; then
    printf '{"features":['
    local first=1
    for f in "${feats[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '"%s"' "$(json_escape "$f")"
    done
    printf '],"waves":['
    first=1
    for ((w = 0; w <= max_w; w++)); do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"wave":%s,"features":[' "$w"
      local ff=1
      for ((i = 0; i < n; i++)); do
        [ "${wave_of[i]}" -eq "$w" ] || continue
        [ "$ff" -eq 1 ] || printf ','
        ff=0
        printf '"%s"' "$(json_escape "${feats[i]}")"
      done
      printf ']}'
    done
    printf '],"wave_of":{'
    first=1
    for ((i = 0; i < n; i++)); do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '"%s":%s' "$(json_escape "${feats[i]}")" "${wave_of[i]}"
    done
    printf '}}\n'
    return 0
  fi

  for ((w = 0; w <= max_w; w++)); do
    printf 'wave %s:' "$w"
    for ((i = 0; i < n; i++)); do
      [ "${wave_of[i]}" -eq "$w" ] || continue
      printf ' %s' "${feats[i]}"
    done
    printf '\n'
  done
}

main() {
  [ "$#" -ge 1 ] || usage
  local cmd=$1
  shift
  case "$cmd" in
    pairs) cmd_pairs "$@" ;;
    waves) cmd_waves "$@" ;;
    files) cmd_files "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

main "$@"
