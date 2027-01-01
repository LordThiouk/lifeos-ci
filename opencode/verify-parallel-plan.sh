#!/usr/bin/env bash
# Planificateur / collecteur verify parallèle (lot C).
#
#   opencode/verify-parallel-plan.sh matrix \
#     --isa I [--features F1,F2] [--json]
#     → lignes feature<TAB>agent<TAB>target_agent<TAB>role_label
#       ou JSON {matrix:[...], features:[...]}
#
#   opencode/verify-parallel-plan.sh feature-verdict \
#     --cache-dir D --isa I --feature F --repo R
#     → PASS|BLOCK (PASS ssi 3 rôles PASS au hash courant)
#
#   opencode/verify-parallel-plan.sh recap-table \
#     --cache-dir D --isa I --repo R [--features F1,F2] [--sha S]
#     → markdown table + statut par feature
#
#   opencode/verify-parallel-plan.sh blocked-features \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → liste des features non PASS (une par ligne)
#   opencode/verify-parallel-plan.sh waiting-features \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → features en attente de décision (échec sans verdict / verdict absent)
#   opencode/verify-parallel-plan.sh retryable-features \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → features à relancer depuis build (BLOCK explicite seulement)
#
# Rôles grille : code-review (code-reviewer), silas (Silas), forge-audit (Forge).
# Branches d'état : verify/<isa>/<feature>/<agent> (réemploi noms existants).
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

# agent | target_agent | role_label (affichage commentaires)
ROLES=$'code-review\tcode-reviewer\tcode-reviewer\nsilas\tSilas\tSilas\nforge-audit\tForge\tForge\n'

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

# job_name GHA : ^[A-Za-z0-9._-]{1,64}$ — le « + » des groupes F1+F2 est interdit.
slug_job_token() {
  printf '%s' "${1-}" | tr '+' '_' | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//; s/__*/_/g'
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

# Features atomiques (sans fusion <3 ISC) depuis ## Features.
list_atomic_features() {
  local isa=$1
  [ -f "$isa" ] || die "ISA introuvable : $isa"
  awk '
    BEGIN { inf = 0 }
    /^##[ \t]+Features[ \t]*$/ { inf = 1; next }
    inf && /^##[ \t]+/ { inf = 0; next }
    inf && /^###[ \t]+F[0-9]+(\.[0-9]+)?[ \t]*[·\-–—]/ {
      line = $0
      if (match(line, /F[0-9]+(\.[0-9]+)?/)) {
        print substr(line, RSTART, RLENGTH)
      }
    }
  ' "$isa"
}

resolve_features() {
  local isa=$1 features_arg=${2-}
  if [ -n "$features_arg" ]; then
    parse_features_arg "$features_arg"
    return 0
  fi
  # Défaut : groupes isa-features (fusion <3 ISC). Fallback atomique si vide.
  local ids
  ids=$("$HERE/isa-features.sh" list "$isa" --json | jq -r '.features[].id')
  if [ -z "$ids" ]; then
    list_atomic_features "$isa"
  else
    printf '%s\n' "$ids"
  fi
}

cmd_matrix() {
  local isa="" features_arg="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "matrix : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] || die "matrix : --isa requis"
  command -v jq >/dev/null 2>&1 || die "jq requis"

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    feats+=("$f")
  done < <(resolve_features "$isa" "$features_arg")
  [ "${#feats[@]}" -gt 0 ] || die "matrix : aucune feature"

  if [ "$json" -eq 1 ]; then
    printf '{"features":['
    local first=1
    for f in "${feats[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '"%s"' "$(json_escape "$f")"
    done
    printf '],"matrix":['
    first=1
    for f in "${feats[@]}"; do
      while IFS=$'\t' read -r agent target label; do
        [ -n "$agent" ] || continue
        [ "$first" -eq 1 ] || printf ','
        first=0
        printf '{"feature":"%s","agent":"%s","target_agent":"%s","role_label":"%s","job_suffix":"%s-%s"}' \
          "$(json_escape "$f")" "$(json_escape "$agent")" \
          "$(json_escape "$target")" "$(json_escape "$label")" \
          "$(json_escape "$(slug_job_token "$f")")" "$(json_escape "$(slug_job_token "$agent")")"
      done <<< "$ROLES"
    done
    printf ']}\n'
    return 0
  fi

  for f in "${feats[@]}"; do
    while IFS=$'\t' read -r agent target label; do
      [ -n "$agent" ] || continue
      printf '%s\t%s\t%s\t%s\n' "$f" "$agent" "$target" "$label"
    done <<< "$ROLES"
  done
}

role_agents() {
  printf '%s\n' "code-review" "silas" "forge-audit"
}

cell_paths() {
  # stdout: verdict_path<TAB>failure_path<TAB>hash
  local cache=$1 isa=$2 feature=$3 role=$4 repo=$5
  local hash slug fslug rslug
  hash=$("$HERE/isa-features.sh" hash "$isa" --feature "$feature" --repo "$repo")
  slug=$(basename "$isa" .md | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//')
  [ -n "$slug" ] || slug=isa
  fslug=$(printf '%s' "$feature" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//')
  rslug=$(printf '%s' "$role" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//')
  printf '%s/verdicts/%s/%s/%s.json\t%s/verdicts/%s/%s/%s.failure.json\t%s\n' \
    "$cache" "$slug" "$fslug" "$rslug" "$cache" "$slug" "$fslug" "$rslug" "$hash"
}

role_waiting() {
  local cache=$1 isa=$2 feature=$3 role=$4 repo=$5
  local f ff hash
  IFS=$'\t' read -r f ff hash <<< "$(cell_paths "$cache" "$isa" "$feature" "$role" "$repo")"
  [ -f "$ff" ] || return 1
  jq -e --arg h "$hash" '.files_hash == $h' "$ff" >/dev/null 2>&1
}

role_explicit_block() {
  local cache=$1 isa=$2 feature=$3 role=$4 repo=$5
  local f ff hash
  IFS=$'\t' read -r f ff hash <<< "$(cell_paths "$cache" "$isa" "$feature" "$role" "$repo")"
  [ -f "$f" ] || return 1
  jq -e --arg h "$hash" '.files_hash == $h and .verdict != "PASS"' "$f" >/dev/null 2>&1
}

cmd_feature_verdict() {
  local cache="" isa="" feature="" repo=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      *) die "feature-verdict : option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$repo" ] \
    || die "feature-verdict : arguments manquants"
  feature=$(normalize_feature_token "$feature")
  local hash role v waiting=0 blocked=0
  hash=$("$HERE/isa-features.sh" hash "$isa" --feature "$feature" --repo "$repo")
  for role in $(role_agents); do
    if role_waiting "$cache" "$isa" "$feature" "$role" "$repo"; then
      waiting=1
      continue
    fi
    v=$("$HERE/verify-verdict.sh" get \
      --cache-dir "$cache" --isa "$isa" --feature "$feature" \
      --role "$role" --files-hash "$hash" 2>/dev/null || true)
    [ "$v" = PASS ] || blocked=1
  done
  if [ "$waiting" -eq 1 ]; then
    printf 'WAITING\n'
  elif [ "$blocked" -eq 1 ]; then
    printf 'BLOCK\n'
  else
    printf 'PASS\n'
  fi
}

load_cell() {
  # stdout: verdict|reason|sha|model|files_hash
  local cache=$1 isa=$2 feature=$3 role=$4 repo=$5
  local hash f ff
  IFS=$'\t' read -r f ff hash <<< "$(cell_paths "$cache" "$isa" "$feature" "$role" "$repo")"
  if [ -f "$ff" ] && jq -e --arg h "$hash" '.files_hash == $h' "$ff" >/dev/null 2>&1; then
    jq -r --arg h "$hash" \
      '[ "BLOCK", ("échec sans verdict (" + (.status // "sans-verdict") + ") : " + (.reason // "sans détail") | gsub("\\|"; "/")), (.sha // "_"), (.model // "_"), $h ] | join("|")' "$ff"
    return 0
  fi
  if [ ! -f "$f" ]; then
    printf 'BLOCK|verdict absent|_|_|%s\n' "$hash"
    return 0
  fi
  if ! jq -e --arg h "$hash" '.files_hash == $h' "$f" >/dev/null 2>&1; then
    printf 'BLOCK|hash périmé (ISC/files changés)|_|_|%s\n' "$hash"
    return 0
  fi
  jq -r --arg h "$hash" \
    '[.verdict, (.reason // ""), (.sha // "_"), (.model // "_"), $h] | join("|")' "$f"
}

cmd_recap_table() {
  local cache="" isa="" repo="" features_arg="" sha="_"
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      *) die "recap-table : option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$repo" ] \
    || die "recap-table : arguments manquants"

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] && feats+=("$f")
  done < <(resolve_features "$isa" "$features_arg")

  printf '| Feature | code-reviewer | Silas | Forge | Feature |\n'
  printf '| --- | --- | --- | --- | --- |\n'
  local feat fv cr si fo line v
  for feat in "${feats[@]}"; do
    cr=BLOCK; si=BLOCK; fo=BLOCK
    line=$(load_cell "$cache" "$isa" "$feat" code-review "$repo")
    v=${line%%|*}; cr=$v
    line=$(load_cell "$cache" "$isa" "$feat" silas "$repo")
    v=${line%%|*}; si=$v
    line=$(load_cell "$cache" "$isa" "$feat" forge-audit "$repo")
    v=${line%%|*}; fo=$v
    fv=BLOCK
    [ "$cr" = PASS ] && [ "$si" = PASS ] && [ "$fo" = PASS ] && fv=PASS
    printf '| %s | %s | %s | %s | **%s** |\n' "\`$feat\`" "$cr" "$si" "$fo" "$fv"
  done
  printf '\nSHA grille : %s\n' "\`$sha\`"
}

cmd_blocked_features() {
  local cache="" isa="" repo="" features_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      *) die "blocked-features : option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$repo" ] \
    || die "blocked-features : arguments manquants"
  local f fv
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    fv=$(cmd_feature_verdict --cache-dir "$cache" --isa "$isa" --feature "$f" --repo "$repo")
    [ "$fv" = PASS ] || printf '%s\n' "$f"
  done < <(resolve_features "$isa" "$features_arg")
}

cmd_waiting_features() {
  local cache="" isa="" repo="" features_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      *) die "waiting-features : option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$repo" ] \
    || die "waiting-features : arguments manquants"
  local f role wait=0 explicit=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    wait=0; explicit=0
    for role in $(role_agents); do
      if role_waiting "$cache" "$isa" "$f" "$role" "$repo"; then
        wait=1
      elif role_explicit_block "$cache" "$isa" "$f" "$role" "$repo"; then
        explicit=1
      fi
    done
    if [ "$wait" -eq 1 ]; then
      printf '%s\n' "$f"
    elif [ "$explicit" -eq 0 ]; then
      local fv
      fv=$(cmd_feature_verdict --cache-dir "$cache" --isa "$isa" --feature "$f" --repo "$repo")
      [ "$fv" = PASS ] || printf '%s\n' "$f"
    fi
  done < <(resolve_features "$isa" "$features_arg")
}

cmd_retryable_features() {
  local cache="" isa="" repo="" features_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      *) die "retryable-features : option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$repo" ] \
    || die "retryable-features : arguments manquants"
  local f role wait=0 explicit=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    wait=0; explicit=0
    for role in $(role_agents); do
      if role_waiting "$cache" "$isa" "$f" "$role" "$repo"; then
        wait=1
      elif role_explicit_block "$cache" "$isa" "$f" "$role" "$repo"; then
        explicit=1
      fi
    done
    if [ "$wait" -eq 0 ] && [ "$explicit" -eq 1 ]; then
      printf '%s\n' "$f"
    fi
  done < <(resolve_features "$isa" "$features_arg")
}

cmd_cell_fields() {
  # Pour post-cell : charge verdict/reason/sha/model
  local cache="" isa="" feature="" role="" repo=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      *) die "cell-fields : option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$role" ] && [ -n "$repo" ] \
    || die "cell-fields : arguments manquants"
  feature=$(normalize_feature_token "$feature")
  local line verdict reason sha model hash
  line=$(load_cell "$cache" "$isa" "$feature" "$role" "$repo")
  IFS='|' read -r verdict reason sha model hash <<< "$line"
  printf 'verdict=%s\n' "$verdict"
  printf 'reason=%s\n' "$reason"
  printf 'sha=%s\n' "$sha"
  printf 'model=%s\n' "$model"
  printf 'files_hash=%s\n' "$hash"
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift || true
case "$cmd" in
  matrix) cmd_matrix "$@" ;;
  feature-verdict) cmd_feature_verdict "$@" ;;
  recap-table) cmd_recap_table "$@" ;;
  blocked-features) cmd_blocked_features "$@" ;;
  waiting-features) cmd_waiting_features "$@" ;;
  retryable-features) cmd_retryable_features "$@" ;;
  cell-fields) cmd_cell_fields "$@" ;;
  list-atomic)
    [ -n "${1-}" ] || die "list-atomic : chemin ISA requis"
    [ "${1-}" = "--isa" ] && shift
    list_atomic_features "${1:?}"
    ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd" ;;
esac
