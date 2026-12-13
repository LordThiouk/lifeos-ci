#!/usr/bin/env bash
# close-prep déterministe (lot P4) — 0 LLM, 0 opencode, 0 merge.
#
#   isa-pipeline-close-prep.sh check \
#     --isa I --state S [--repo-dir D]
#   isa-pipeline-close-prep.sh run \
#     --isa I --state S --repo OWNER/NAME --pr N \
#     [--branch B] [--head-sha SHA] [--run-url U] [--max-parallel N] \
#     [--isa-rel PATH] [--out-recap F] [--dry-run]
#
# Préconditions (refus sinon, exit 3) :
#   - toutes les cases ISC/Bridge auto cochées ([x]) ;
#     [scope:phase-2|deferred — raison≥3] ouverts exclus (aligné #101 / IsaFeatures)
#   - aucune [scope:human] ouverte
#   - max_global == PASS dans l'état
#   - close_prep pas déjà DONE (alors no-op ok)
#
# Action : récap markdown déterministe + upsert dash DONE + marque close_prep=DONE
# dans l'état (si fichier writable). Jamais main/master, jamais fr-close-max LLM.
# shellcheck disable=SC2015,SC2016  # && || garde ; backticks markdown littéraux
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
DEFAULT_MAX_PARALLEL=2

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
refuse() { printf '%s: refuse : %s\n' "$PROG" "$*" >&2; exit 3; }
usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

require_jq() { command -v jq >/dev/null 2>&1 || die "jq requis"; }

state_get() {
  local file=$1 expr=$2 default=${3-}
  local v
  v=$(jq -r "$expr // empty" "$file" 2>/dev/null || true)
  if [ -z "$v" ] || [ "$v" = null ]; then printf '%s' "$default"; else printf '%s' "$v"; fi
}

norm_status() {
  local s=${1-}
  s=${s^^}
  case "$s" in
    PASS|OK) printf 'PASS' ;;
    DONE) printf 'DONE' ;;
    BLOCK|FAIL) printf 'BLOCK' ;;
    *) printf 'PENDING' ;;
  esac
}

# Compte les claims ouvertes hors [scope:phase-2|deferred — raison≥3]
# (ligne ou titre ###), aligné max-global-preflight-gate / IsaFeatures.parseScopeTag.
isa_all_checked() {
  local isa=$1 open
  open=$(awk '
    BEGIN { fence=0; block_kind="" }
    function scope_kind(s,   tag, kind, rest, reason) {
      if (match(s, /\[scope:[[:space:]]*[A-Za-z0-9_-]+[[:space:]]*[—–-][[:space:]]*[^\]]+\]/) == 0)
        return ""
      tag = substr(s, RSTART, RLENGTH)
      sub(/^\[scope:[[:space:]]*/, "", tag)
      sub(/\]$/, "", tag)
      if (match(tag, /^[A-Za-z0-9_-]+/) == 0) return ""
      kind = tolower(substr(tag, RSTART, RLENGTH))
      rest = substr(tag, RSTART + RLENGTH)
      sub(/^[[:space:]]+/, "", rest)
      if (match(rest, /^[—–-]/) == 0) return ""
      reason = substr(rest, RSTART + RLENGTH)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", reason)
      if (length(reason) < 3) return ""
      if (kind == "human") return "human"
      if (kind == "phase-2") return "phase2"
      if (kind == "deferred") return "deferred"
      return ""
    }
    /^```|^~~~/ { fence = !fence; next }
    fence { next }
    /^###[[:space:]]/ { block_kind = scope_kind($0); next }
    /^#{1,2}[[:space:]]/ { block_kind=""; next }
    # ID claim immédiatement après la case (pas une mention ISC dans Remaining Work).
    /^- \[[ ]\] / {
      if (match($0, /^- \[[ ]\] (\*\*)?(ISC|Bridge)-[A-Za-z0-9._-]+/) == 0) next
      own = scope_kind($0)
      kind = (own != "") ? own : block_kind
      if (kind == "phase2" || kind == "deferred") next
      c++
    }
    END { print c+0 }
  ' "$isa")
  [ "$open" = 0 ]
}

human_open_list() {
  local isa=$1
  "$HERE/human-tick-pr.sh" candidates "$isa" 2>/dev/null || true
}

# Vérifie préconditions. stdout : ok|already-done|refuse:…
# exit 0 = ok à lancer ou already-done ; 3 = refuse.
cmd_check() {
  local isa="" state="" repo=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --isa) isa=${2-}; shift 2 ;;
      --state) state=${2-}; shift 2 ;;
      --repo-dir) repo=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "check : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "check : --isa requis"
  [ -n "$state" ] && [ -f "$state" ] || die "check : --state requis"
  require_jq
  # repo-dir optionnel (réservé extensions futures / hash ISC).
  : "${repo:=}"

  local close_prep
  close_prep=$(norm_status "$(state_get "$state" '.close_prep' PENDING)")
  if [ "$close_prep" = DONE ]; then
    printf 'already-done\n'
    return 0
  fi

  local max_global
  max_global=$(norm_status "$(state_get "$state" '.max_global' PENDING)")
  [ "$max_global" = PASS ] || { printf 'refuse:max_global=%s\n' "$max_global"; return 3; }

  if ! isa_all_checked "$isa"; then
    printf 'refuse:isc_open\n'
    return 3
  fi

  local humans
  humans=$(human_open_list "$isa" | tr '\n' ' ' | sed 's/[[:space:]]*$//')
  if [ -n "$humans" ]; then
    printf 'refuse:human_open:%s\n' "$humans"
    return 3
  fi

  printf 'ok\n'
  return 0
}

write_recap() {
  local isa=$1 state=$2 out=$3 sha=${4-} next=${5-done}
  local maxg vera serena
  maxg=$(norm_status "$(state_get "$state" '.max_global' PENDING)")
  vera=$(norm_status "$(state_get "$state" '.vera.status' PENDING)")
  serena=$(norm_status "$(state_get "$state" '.serena.status' PENDING)")
  {
    printf '# close-prep — récap déterministe\n\n'
    printf '| Champ | Valeur |\n| --- | --- |\n'
    printf '| ISA | `%s` |\n' "$(basename "$isa")"
    printf '| Vera | `%s` |\n' "$vera"
    printf '| Serena | `%s` |\n' "$serena"
    printf '| Max global | `%s` |\n' "$maxg"
    printf '| SHA | `%s` |\n' "${sha:-—}"
    printf '| next_step | `%s` |\n' "$next"
    printf '| llm | `false` |\n'
    printf '\n_Aucun merge, aucun push main/master, aucun appel opencode._\n'
  } > "$out"
}

cmd_run() {
  local isa="" state="" repo="" pr="" branch="" sha="" run_url="" \
    maxp=$DEFAULT_MAX_PARALLEL isa_rel="" out_recap="" dry=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --isa) isa=${2-}; shift 2 ;;
      --state) state=${2-}; shift 2 ;;
      --repo) repo=${2-}; shift 2 ;;
      --pr) pr=${2-}; shift 2 ;;
      --branch) branch=${2-}; shift 2 ;;
      --head-sha) sha=${2-}; shift 2 ;;
      --run-url) run_url=${2-}; shift 2 ;;
      --max-parallel) maxp=${2-}; shift 2 ;;
      --isa-rel) isa_rel=${2-}; shift 2 ;;
      --out-recap) out_recap=${2-}; shift 2 ;;
      --dry-run) dry=1; shift ;;
      -h|--help) usage ;;
      *) die "run : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "run : --isa requis"
  [ -n "$state" ] && [ -f "$state" ] || die "run : --state requis"
  [ -n "$repo" ] || die "run : --repo requis"
  [ -n "$pr" ] || die "run : --pr requis"
  case "${branch:-}" in main|master) die "run : branche interdite" ;; esac
  require_jq

  local check_out rc=0
  set +e
  check_out=$(cmd_check --isa "$isa" --state "$state")
  rc=$?
  set -e
  printf '%s\n' "$check_out"
  if [ "$rc" -eq 3 ]; then
    refuse "$check_out"
  fi
  [ "$rc" -eq 0 ] || die "check rc=$rc"

  if [ "$check_out" = already-done ]; then
    printf 'status=already-done next_step=done\n'
    return 0
  fi

  local recap
  recap=${out_recap:-$(mktemp)}
  [ -n "$out_recap" ] || trap 'rm -f "$recap"' RETURN
  if [ -z "$sha" ]; then
    sha=$(state_get "$state" '.head_sha' "")
  fi
  write_recap "$isa" "$state" "$recap" "$sha" "done"

  # Marque état local (writable) — pas de push ici.
  local tmp
  tmp=$(mktemp)
  jq --arg s "${sha}" '
    .close_prep = "DONE"
    | .next_step = "done"
    | .phase = "done"
    | .reason = "close-prep déterministe (0 LLM)"
    | if $s != "" then .head_sha = $s else . end
  ' "$state" > "$tmp"
  if [ "$dry" -eq 0 ]; then
    mv "$tmp" "$state"
  else
    rm -f "$tmp"
  fi

  local dash_args=(
    upsert
    --isa "$isa"
    --state "$state"
    --repo "$repo"
    --pr "$pr"
    --next-step "done"
    --reason "close-prep déterministe (0 LLM)"
    --max-parallel "$maxp"
  )
  [ -n "$branch" ] && dash_args+=(--branch "$branch")
  [ -n "$sha" ] && dash_args+=(--head-sha "$sha")
  [ -n "$run_url" ] && dash_args+=(--run-url "$run_url")
  [ -n "$isa_rel" ] && dash_args+=(--isa-rel "$isa_rel")
  [ "$dry" -eq 1 ] && dash_args+=(--dry-run)

  bash "$HERE/isa-pipeline-dashboard.sh" "${dash_args[@]}"
  printf 'status=ok next_step=done llm=false\n'
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift
case "$cmd" in
  check) cmd_check "$@" ;;
  run) cmd_run "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd (check|run)" ;;
esac
