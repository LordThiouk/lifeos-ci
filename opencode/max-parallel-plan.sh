#!/usr/bin/env bash
# Planificateur / collecteur Max parallèle (lot D).
#
#   opencode/max-parallel-plan.sh matrix \
#     --isa I [--features F1,F2] [--json]
#     → JSON {matrix:[{feature,agent,target_agent,job_suffix}], features:[...]}
#       ou lignes feature<TAB>agent<TAB>target_agent
#
#   opencode/max-parallel-plan.sh feature-verdict \
#     --cache-dir D --isa I --feature F --repo R
#     → PASS|BLOCK (PASS ssi rôle max PASS au hash courant)
#
#   opencode/max-parallel-plan.sh recap-table \
#     --cache-dir D --isa I --repo R [--features F1,F2] [--sha S] [--global PASS|BLOCK|SKIP|PENDING]
#     → markdown : Max/feature + ligne Max global (PENDING = all PASS, Max global à lancer)
#
#   opencode/max-parallel-plan.sh blocked-features \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → features Max non PASS (une par ligne)
#   opencode/max-parallel-plan.sh waiting-features \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → features Max en attente de décision (échec sans verdict / verdict absent)
#   opencode/max-parallel-plan.sh retryable-features \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → features Max à relancer depuis build (BLOCK explicite seulement)
#
#   opencode/max-parallel-plan.sh all-pass \
#     --cache-dir D --isa I --repo R [--features F1,F2]
#     → yes|no
#
#   opencode/max-parallel-plan.sh cell-fields \
#     --cache-dir D --isa I --feature F --repo R
#     → verdict=… reason=… sha=… model=… files_hash=…
#
# Branches d'état Max/feature : max/<isa>/<feature> (via _agent-run agent=max).
# Verdicts cache : role=max (même schéma verify-verdict.sh).
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//' >&2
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
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"feature":"%s","agent":"max","target_agent":"Max","job_suffix":"%s-max"}' \
        "$(json_escape "$f")" "$(json_escape "$(slug_job_token "$f")")"
    done
    printf ']}\n'
    return 0
  fi

  for f in "${feats[@]}"; do
    printf '%s\tmax\tMax\n' "$f"
  done
}

cell_paths() {
  # stdout: verdict_path<TAB>failure_path<TAB>hash
  local cache=$1 isa=$2 feature=$3 repo=$4
  local hash slug fslug
  hash=$("$HERE/isa-features.sh" hash "$isa" --feature "$feature" --repo "$repo")
  slug=$(basename "$isa" .md | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//')
  [ -n "$slug" ] || slug=isa
  fslug=$(printf '%s' "$feature" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//')
  printf '%s/verdicts/%s/%s/max.json\t%s/verdicts/%s/%s/max.failure.json\t%s\n' \
    "$cache" "$slug" "$fslug" "$cache" "$slug" "$fslug" "$hash"
}

role_waiting() {
  local cache=$1 isa=$2 feature=$3 repo=$4
  local f ff hash
  IFS=$'\t' read -r f ff hash <<< "$(cell_paths "$cache" "$isa" "$feature" "$repo")"
  [ -f "$ff" ] || return 1
  jq -e --arg h "$hash" '.files_hash == $h' "$ff" >/dev/null 2>&1
}

role_explicit_block() {
  local cache=$1 isa=$2 feature=$3 repo=$4
  local f ff hash
  IFS=$'\t' read -r f ff hash <<< "$(cell_paths "$cache" "$isa" "$feature" "$repo")"
  [ -f "$f" ] || return 1
  jq -e --arg h "$hash" '.files_hash == $h and .verdict != "PASS"' "$f" >/dev/null 2>&1
}

load_cell() {
  # stdout: verdict|reason|sha|model|files_hash
  local cache=$1 isa=$2 feature=$3 repo=$4
  local hash f ff
  IFS=$'\t' read -r f ff hash <<< "$(cell_paths "$cache" "$isa" "$feature" "$repo")"
  if [ -f "$ff" ] && jq -e --arg h "$hash" '.files_hash == $h' "$ff" >/dev/null 2>&1; then
    jq -r --arg h "$hash" \
      '[ "BLOCK", ("échec sans verdict (" + (.status // "sans-verdict") + ") : " + (.reason // "sans détail") | gsub("\\|"; "/")), (.sha // "_"), (.model // "_"), $h ] | join("|")' "$ff"
    return 0
  fi
  if [ ! -f "$f" ]; then
    printf 'BLOCK|verdict Max absent|_|_|%s\n' "$hash"
    return 0
  fi
  if ! jq -e --arg h "$hash" '.files_hash == $h' "$f" >/dev/null 2>&1; then
    printf 'BLOCK|hash périmé (ISC/files changés)|_|_|%s\n' "$hash"
    return 0
  fi
  # Sanitizer reason : un « | » dans le motif (tableau Markdown task_done) cassait
  # le split cell-fields / récap (sha/model décalés).
  jq -r --arg h "$hash" \
    '[.verdict, ((.reason // "") | gsub("\\|"; "/")), (.sha // "_"), (.model // "_"), $h] | join("|")' "$f"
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
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$feature" ] || [ -z "$repo" ]; then
    die "feature-verdict : arguments manquants"
  fi
  feature=$(normalize_feature_token "$feature")
  local hash v
  hash=$("$HERE/isa-features.sh" hash "$isa" --feature "$feature" --repo "$repo")
  if role_waiting "$cache" "$isa" "$feature" "$repo"; then
    printf 'WAITING\n'
    return 0
  fi
  v=$("$HERE/verify-verdict.sh" get \
    --cache-dir "$cache" --isa "$isa" --feature "$feature" \
    --role max --files-hash "$hash" 2>/dev/null || true)
  if [ "$v" = PASS ]; then
    printf 'PASS\n'
  else
    printf 'BLOCK\n'
  fi
}

cmd_recap_table() {
  local cache="" isa="" repo="" features_arg="" sha="_" global="SKIP"
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --global) global=$2; shift 2 ;;
      *) die "recap-table : option inconnue : $1" ;;
    esac
  done
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$repo" ]; then
    die "recap-table : arguments manquants"
  fi
  case "${global^^}" in
    PASS|BLOCK|SKIP|PENDING) global=${global^^} ;;
    *) die "recap-table : --global invalide (PASS|BLOCK|SKIP|PENDING)" ;;
  esac

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] && feats+=("$f")
  done < <(resolve_features "$isa" "$features_arg")

  printf '| Feature | Max feature | Notes |\n'
  printf '| --- | --- | --- |\n'
  local feat fv line v reason
  for feat in "${feats[@]}"; do
    line=$(load_cell "$cache" "$isa" "$feat" "$repo")
    v=${line%%|*}
    reason=${line#*|}
    reason=${reason%%|*}
    fv=$v
    if [ "$fv" = PASS ]; then
      printf '| %s | **PASS** | — |\n' "\`$feat\`"
    else
      printf '| %s | **BLOCK** | %s |\n' "\`$feat\`" "${reason:-verdict Max absent/BLOCK}"
    fi
  done
  printf '\n| Max global | Verdict |\n'
  printf '| --- | --- |\n'
  case "$global" in
    PASS) printf '| cohérence d'\''ensemble | **PASS** |\n' ;;
    BLOCK) printf '| cohérence d'\''ensemble | **BLOCK** |\n' ;;
    SKIP) printf '| cohérence d'\''ensemble | **SKIP** (au moins un Max feature BLOCK/absent) |\n' ;;
    PENDING) printf '| cohérence d'\''ensemble | **PENDING** (Max global à lancer) |\n' ;;
  esac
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
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$repo" ]; then
    die "blocked-features : arguments manquants"
  fi
  [ -f "$isa" ] || die "blocked-features : ISA introuvable : $isa"
  # Capturer resolve_features hors process-sub : un die dans < <(...) est sinon
  # avalé et blocked-features / all-pass concluent à tort « aucun BLOCK ».
  local feat_list f fv
  feat_list=$(resolve_features "$isa" "$features_arg") \
    || die "blocked-features : resolve_features a échoué"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    fv=$(cmd_feature_verdict --cache-dir "$cache" --isa "$isa" --feature "$f" --repo "$repo")
    [ "$fv" = PASS ] || printf '%s\n' "$f"
  done <<< "$feat_list"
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
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$repo" ]; then
    die "waiting-features : arguments manquants"
  fi
  local feat_list f fv
  feat_list=$(resolve_features "$isa" "$features_arg") \
    || die "waiting-features : resolve_features a échoué"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if role_waiting "$cache" "$isa" "$f" "$repo"; then
      printf '%s\n' "$f"
    elif ! role_explicit_block "$cache" "$isa" "$f" "$repo"; then
      fv=$(cmd_feature_verdict --cache-dir "$cache" --isa "$isa" --feature "$f" --repo "$repo")
      [ "$fv" = PASS ] || printf '%s\n' "$f"
    fi
  done <<< "$feat_list"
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
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$repo" ]; then
    die "retryable-features : arguments manquants"
  fi
  local feat_list f
  feat_list=$(resolve_features "$isa" "$features_arg") \
    || die "retryable-features : resolve_features a échoué"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if ! role_waiting "$cache" "$isa" "$f" "$repo" \
      && role_explicit_block "$cache" "$isa" "$f" "$repo"; then
      printf '%s\n' "$f"
    fi
  done <<< "$feat_list"
}

cmd_all_pass() {
  local cache="" isa="" repo="" features_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      *) die "all-pass : option inconnue : $1" ;;
    esac
  done
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$repo" ]; then
    die "all-pass : arguments manquants"
  fi
  # Ne jamais avaler l'échec : une erreur de calcul ne doit pas ouvrir Max global.
  local blocked
  blocked=$(cmd_blocked_features --cache-dir "$cache" --isa "$isa" --repo "$repo" \
    --features "$features_arg") \
    || die "all-pass : blocked-features a échoué"
  if [ -z "$blocked" ]; then
    printf 'yes\n'
  else
    printf 'no\n'
  fi
}

cmd_cell_fields() {
  local cache="" isa="" feature="" repo=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      *) die "cell-fields : option inconnue : $1" ;;
    esac
  done
  if [ -z "$cache" ] || [ -z "$isa" ] || [ -z "$feature" ] || [ -z "$repo" ]; then
    die "cell-fields : arguments manquants"
  fi
  feature=$(normalize_feature_token "$feature")
  local line verdict reason sha model hash
  line=$(load_cell "$cache" "$isa" "$feature" "$repo")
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
  all-pass) cmd_all_pass "$@" ;;
  cell-fields) cmd_cell_fields "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd" ;;
esac
