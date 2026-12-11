#!/usr/bin/env bash
# Planificateur grille build parallèle par feature (lot B).
#
#   opencode/build-parallel-plan.sh matrix \
#     --isa I --run-id R [--features F1,F2] [--json]
#     → JSON {features,waves,matrix,merge_order,isa_slug,parent_sha_required:true}
#       matrix cellules : feature, agent, target_agent, build_branch, wave, job_suffix
#       Branches : build/<isa-slug>/<feature-slug>-<run_id>
#
#   opencode/build-parallel-plan.sh wave-matrix \
#     --isa I --run-id R --wave N [--features F1,F2] [--json]
#     → sous-matrice d'une vague (pour jobs GHA wave0..waveN)
#
#   opencode/build-parallel-plan.sh branch-name \
#     --isa I --feature F --run-id R
#     → build/<slug>/<fslug>-<run_id>
#
#   opencode/build-parallel-plan.sh agents [--json]
#     → les 4 agents build FullRun (aditi-ui, engineer, anvil, forge-code)
#
#   opencode/build-parallel-plan.sh assert-no-mid-sign --workflow F
#     → vérifie qu'un YAML de grille ne signe / ne crée pas de PR mid-flight
#
# Timeout cible des cellules : 28 ; max-parallel défaut 3 (côté workflow).
# Aucune écriture dépôt ici (sauf assert lecture).
# shellcheck disable=SC2015  # garde [a] && [b] || die (idiome dépôt)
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

slug_token() {
  printf '%s' "${1-}" | tr '+' '_' | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//; s/__*/_/g'
}

isa_slug_of() {
  local isa=$1
  local base
  base=$(basename "$isa" .md)
  slug_token "$base"
}

# Agents build FullRun (ordre merge-back / signature inchangé vs fr-fullrun).
AGENTS_TSV=$'aditi-ui\tDesigner\nengineer\tEngineer\nanvil\tAnvil\nforge-code\tForge'

cmd_agents() {
  local json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --json) json=1; shift ;;
      *) die "agents : option inconnue : $1" ;;
    esac
  done
  if [ "$json" -eq 1 ]; then
    printf '['
    local first=1 agent target
    while IFS=$'\t' read -r agent target; do
      [ -n "$agent" ] || continue
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"agent":"%s","target_agent":"%s"}' \
        "$(json_escape "$agent")" "$(json_escape "$target")"
    done <<< "$AGENTS_TSV"
    printf ']\n'
    return 0
  fi
  printf '%s\n' "$AGENTS_TSV"
}

build_branch_name() {
  local isa=$1 feature=$2 run_id=$3
  local islug fslug
  islug=$(isa_slug_of "$isa")
  [ -n "$islug" ] || islug=isa
  fslug=$(slug_token "$feature")
  [ -n "$fslug" ] || fslug=feature
  printf '%s' "$run_id" | grep -Eq '^[A-Za-z0-9._-]{1,64}$' \
    || die "run_id invalide : $run_id"
  printf 'build/%s/%s-%s\n' "$islug" "$fslug" "$run_id"
}

cmd_branch_name() {
  local isa="" feature="" run_id=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --run-id) run_id=$2; shift 2 ;;
      *) die "branch-name : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$run_id" ] \
    || die "branch-name : --isa --feature --run-id requis"
  feature=$(normalize_feature_token "$feature")
  build_branch_name "$isa" "$feature" "$run_id"
}

emit_matrix_json() {
  local isa=$1 run_id=$2 features_arg=$3 wave_filter=${4--1}
  command -v jq >/dev/null 2>&1 || die "jq requis"
  [ -f "$isa" ] || die "ISA introuvable : $isa"

  local waves_json
  waves_json=$("$HERE/feature-overlap.sh" waves --isa "$isa" --features "$features_arg" --json)

  local islug
  islug=$(isa_slug_of "$isa")
  [ -n "$islug" ] || islug=isa

  local features
  features=$(printf '%s' "$waves_json" | jq -c '.features')

  printf '{"isa_slug":"%s","run_id":"%s","parent_sha_required":true,"timeout_minutes_default":28,"max_parallel_default":3,' \
    "$(json_escape "$islug")" "$(json_escape "$run_id")"
  printf '"features":%s,' "$features"
  printf '"waves":%s,' "$(printf '%s' "$waves_json" | jq -c '.waves')"

  # merge_order = features dans l'ordre des vagues (puis ordre déclaré)
  printf '"merge_order":'
  printf '%s' "$waves_json" | jq -c '[.waves[].features[]]'

  printf ',"matrix":['
  local first=1
  local feature agent target branch fslug aslug
  local nw wi
  nw=$(printf '%s' "$waves_json" | jq '.waves | length')
  for ((wi = 0; wi < nw; wi++)); do
    [ "$wave_filter" -lt 0 ] || [ "$wi" -eq "$wave_filter" ] || continue
    while IFS= read -r feature; do
      [ -n "$feature" ] || continue
      while IFS=$'\t' read -r agent target; do
        [ -n "$agent" ] || continue
        branch=$(build_branch_name "$isa" "$feature" "$run_id")
        fslug=$(slug_token "$feature")
        aslug=$(slug_token "$agent")
        [ "$first" -eq 1 ] || printf ','
        first=0
        printf '{"feature":"%s","agent":"%s","target_agent":"%s","build_branch":"%s","wave":%s,"job_suffix":"%s-%s"}' \
          "$(json_escape "$feature")" "$(json_escape "$agent")" \
          "$(json_escape "$target")" "$(json_escape "$branch")" \
          "$wi" "$(json_escape "$fslug")" "$(json_escape "$aslug")"
      done <<< "$AGENTS_TSV"
    done < <(printf '%s' "$waves_json" | jq -r --argjson i "$wi" '.waves[$i].features[]')
  done
  printf ']}\n'
}

cmd_matrix() {
  local isa="" run_id="" features_arg="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --run-id) run_id=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "matrix : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -n "$run_id" ] || die "matrix : --isa et --run-id requis"
  # JSON structuré (consommé par GHA) ; --json accepté pour symétrie CLI.
  : "$json"
  emit_matrix_json "$isa" "$run_id" "$features_arg" -1
}

cmd_wave_matrix() {
  local isa="" run_id="" features_arg="" wave="" features_only=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --run-id) run_id=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --wave) wave=$2; shift 2 ;;
      --features-only) features_only=1; shift ;;
      --json) shift ;;
      *) die "wave-matrix : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -n "$run_id" ] && [ -n "$wave" ] \
    || die "wave-matrix : --isa --run-id --wave requis"
  [[ "$wave" =~ ^[0-9]+$ ]] || die "wave-matrix : wave invalide"
  if [ "$features_only" -eq 1 ]; then
    local full
    full=$(emit_matrix_json "$isa" "$run_id" "$features_arg" "$wave")
    # Une cellule par feature (agents enchaînés dans fr-build-feature.yml).
    printf '%s' "$full" | jq -c --argjson wave "$wave" '{
      wave: $wave,
      features: ([.matrix[].feature] | unique),
      matrix: (
        [.matrix[] | {feature, build_branch, wave, job_suffix: (.job_suffix | split("-")[0])}]
        | unique_by(.feature)
      ),
      empty: (([.matrix[].feature] | unique | length) == 0)
    }'
    return 0
  fi
  emit_matrix_json "$isa" "$run_id" "$features_arg" "$wave"
}

cmd_assert_no_mid_sign() {
  local wf=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --workflow) wf=$2; shift 2 ;;
      *) die "assert-no-mid-sign : option inconnue : $1" ;;
    esac
  done
  [ -n "$wf" ] && [ -f "$wf" ] || die "assert-no-mid-sign : --workflow requis"
  local dir feature_wf
  dir=$(cd "$(dirname "$wf")" && pwd)
  feature_wf="$dir/fr-build-feature.yml"
  # Grille : fr-build-feature force skip_sign_carry + skip_pr ; parallel signe seulement en sign_post.
  if [ -f "$feature_wf" ]; then
    grep -q 'skip_sign_carry: true' "$feature_wf" || die "manque skip_sign_carry: true dans fr-build-feature.yml"
    grep -q 'skip_pr: true' "$feature_wf" || die "manque skip_pr: true dans fr-build-feature.yml"
  else
    grep -q 'skip_sign_carry: true' "$wf" || die "manque skip_sign_carry: true dans $wf"
    grep -q 'skip_pr: true' "$wf" || die "manque skip_pr: true dans $wf"
  fi
  grep -q 'fr-build-feature.yml' "$wf" || die "fr-build-parallel doit appeler fr-build-feature"
  # Signature uniquement dans sign_post (après merge_back), jamais dans les waves.
  if awk '
    /^  [a-z0-9_]+:/ { job=$1; sub(/:$/, "", job) }
    /build-sign-post-merge|FullRunSignBuild/ {
      if (job != "sign_post") { bad=1 }
    }
    END { exit bad ? 1 : 0 }
  ' "$wf"; then
    :
  else
    die "signature hors job sign_post dans $wf"
  fi
  grep -q 'sign_post:' "$wf" || die "manque job sign_post"
  grep -q 'merge_back:' "$wf" || die "manque job merge_back"
  printf 'ok\n'
}

main() {
  [ "$#" -ge 1 ] || usage
  local cmd=$1
  shift
  case "$cmd" in
    matrix) cmd_matrix "$@" ;;
    wave-matrix) cmd_wave_matrix "$@" ;;
    branch-name) cmd_branch_name "$@" ;;
    agents) cmd_agents "$@" ;;
    assert-no-mid-sign) cmd_assert_no_mid_sign "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

main "$@"
