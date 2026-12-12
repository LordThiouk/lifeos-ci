#!/usr/bin/env bash
# Réveil opt-in isa-pipeline depuis isa-human-tick (lot P2).
#
#   isa-pipeline-wake.sh should-wake --status S --wake-pipeline BOOL
#   isa-pipeline-wake.sh dispatch \
#     --repo OWNER/NAME --ref REF \
#     --target-repo R --branch B --isa-path I --job-name J \
#     [--pr-number N] [--max-parallel N] [--timeout-minutes N] \
#     [--prompt-path P] [--next-step S] [--dry-run]
#
# Papa D3 : wake_pipeline défaut false ; wake seulement si status=ok ET wake=true.
# Jamais de wake sur timeout/quota/refuse. Jamais -f model.
# Sur ISA produit (MEMORY/…), passer --prompt-path ≠ brick-fullrun.md.
# GH_BIN injecte un mock en tests.
set -euo pipefail

PROG=${0##*/}
DEFAULT_MAX_PARALLEL=2
DEFAULT_TIMEOUT_MINUTES=28

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

gh_bin() { printf '%s' "${GH_BIN:-gh}"; }

truthy() {
  case "${1-}" in
    true|TRUE|True|1|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

cmd_should_wake() {
  local status="" wake="false"
  while [ $# -gt 0 ]; do
    case "$1" in
      --status) status=${2-}; shift 2 ;;
      --wake-pipeline) wake=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "should-wake : option inconnue : $1" ;;
    esac
  done
  [ -n "$status" ] || die "should-wake : --status requis"

  if ! truthy "$wake"; then
    printf 'no reason=wake_pipeline:false\n'
    return 1
  fi
  case "$status" in
    ok)
      printf 'yes reason=ok+wake\n'
      return 0
      ;;
    timeout|quota|limit|oom|error|refuse|"")
      printf 'no reason=status:%s\n' "${status:-empty}"
      return 1
      ;;
    *)
      printf 'no reason=status:%s\n' "$status"
      return 1
      ;;
  esac
}

cmd_dispatch() {
  local repo="" ref="" target="" branch="" isa="" job="isa-pipeline"
  local pr="" max_parallel=$DEFAULT_MAX_PARALLEL timeout_min=$DEFAULT_TIMEOUT_MINUTES
  local prompt_path="" next_step="" dry=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --repo) repo=${2-}; shift 2 ;;
      --ref) ref=${2-}; shift 2 ;;
      --target-repo) target=${2-}; shift 2 ;;
      --branch) branch=${2-}; shift 2 ;;
      --isa-path) isa=${2-}; shift 2 ;;
      --job-name) job=${2-}; shift 2 ;;
      --pr-number) pr=${2-}; shift 2 ;;
      --max-parallel) max_parallel=${2-}; shift 2 ;;
      --timeout-minutes) timeout_min=${2-}; shift 2 ;;
      --prompt-path) prompt_path=${2-}; shift 2 ;;
      --next-step) next_step=${2-}; shift 2 ;;
      --dry-run) dry=1; shift ;;
      -h|--help) usage ;;
      *) die "dispatch : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo" ] || die "dispatch : --repo requis"
  [ -n "$ref" ] || die "dispatch : --ref requis"
  [ -n "$target" ] || die "dispatch : --target-repo requis"
  [ -n "$branch" ] || die "dispatch : --branch requis"
  [ -n "$isa" ] || die "dispatch : --isa-path requis"

  local low=${branch,,}
  [[ "$low" != "main" && "$low" != "master" ]] || die "dispatch : branche interdite"

  # ISA produit : brick-fullrun détourne Vera → fr-fullrun.yml (E2E).
  case "$isa" in
    MEMORY/*|memory/*)
      case "${prompt_path:-prompts:prompts/brick-fullrun.md}" in
        prompts:prompts/brick-fullrun.md|prompts:brick-fullrun.md|"")
          die "dispatch : prompt_path requis (≠ brick-fullrun.md) pour isa_path produit $isa"
          ;;
      esac
      ;;
  esac

  local -a args=(
    workflow run isa-pipeline.yml
    --repo "$repo"
    --ref "$ref"
    -f "target_repo=$target"
    -f "branch=$branch"
    -f "isa_path=$isa"
    -f "job_name=$job"
    -f "max_parallel=$max_parallel"
    -f "timeout_minutes=$timeout_min"
  )
  if [ -n "$pr" ]; then
    args+=(-f "pr_number=$pr")
  fi
  if [ -n "$prompt_path" ]; then
    args+=(-f "prompt_path=$prompt_path")
  fi
  if [ -n "$next_step" ]; then
    args+=(-f "next_step=$next_step")
  fi

  # Interdit : -f model
  if [ "$dry" -eq 1 ]; then
    printf 'DRY'
    local a
    for a in "${args[@]}"; do printf ' %s' "$a"; done
    printf '\n'
    return 0
  fi

  local out
  if out=$("$(gh_bin)" "${args[@]}" 2>&1); then
    printf '%s\n' "$out"
    return 0
  fi
  printf '%s\n' "$out" >&2
  return 1
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift
case "$cmd" in
  should-wake) cmd_should_wake "$@" ;;
  dispatch) cmd_dispatch "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd (should-wake|dispatch)" ;;
esac
