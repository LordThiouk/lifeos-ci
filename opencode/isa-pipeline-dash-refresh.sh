#!/usr/bin/env bash
# Rafraîchit le dash PR après chaque brique (collect-status) — phase + échecs.
#
#   isa-pipeline-dash-refresh.sh build-state \
#     --step S --brick-status B --advance-next N [--head-sha SHA] [--reason R] [--out F]
#
#   isa-pipeline-dash-refresh.sh upsert \
#     --isa I --state S --repo OWNER/NAME --pr N \
#     [--branch B] [--head-sha S] [--run-url U] [--next-step X] [--reason R] \
#     [--max-parallel N] [--isa-rel P] [--dry-run]
#
# Papa : le dash ne doit plus rester figé sur pause-human pendant build/verify/max.
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }

# Mappe brick_status collect → badge dash (PASS/BLOCK/PENDING/…).
brick_to_dash() {
  case "${1:-}" in
    ok|already-done|done) printf 'PASS' ;;
    error|fail|failure) printf 'BLOCK' ;;
    timeout) printf 'TIMEOUT' ;;
    quota|limit) printf 'QUOTA' ;;
    oom|137) printf 'OOM' ;;
    partial|PARTIAL) printf 'PENDING' ;;
    skipped|"") printf 'PENDING' ;;
    *) printf 'BLOCK' ;;
  esac
}

cmd_build_state() {
  local step="" brick="" adv="" sha="" reason="" out=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --step) step=$2; shift 2 ;;
      --brick-status) brick=$2; shift 2 ;;
      --advance-next) adv=$2; shift 2 ;;
      --head-sha) sha=$2; shift 2 ;;
      --reason) reason=$2; shift 2 ;;
      --out) out=$2; shift 2 ;;
      *) die "build-state : option inconnue : $1" ;;
    esac
  done
  [ -n "$step" ] || die "build-state : --step requis"
  [ -n "$brick" ] || die "build-state : --brick-status requis"
  [ -n "$adv" ] || adv=$step
  [ -n "$reason" ] || reason="step=$step brick=$brick → $adv"

  local badge phase next
  badge=$(brick_to_dash "$brick")
  phase=$step
  # Papa voit la phase courante ; next = successeur (ou même step si échec / pause).
  next=$adv
  case "$brick" in
    error|fail|failure|timeout|quota|limit|oom|137) next=$step ;;
  esac

  local vera="PENDING" serena="PENDING" maxg="PENDING" close="PENDING"
  case "$step" in
    vera)
      vera=$badge
      ;;
    serena)
      vera=PASS
      serena=$badge
      ;;
    build-parallel|verify-parallel|max-parallel)
      vera=PASS
      serena=PASS
      ;;
    max-global)
      vera=PASS
      serena=PASS
      maxg=$badge
      ;;
    pause-human)
      vera=PASS
      serena=PASS
      ;;
    close-prep)
      vera=PASS
      serena=PASS
      maxg=PASS
      close=$badge
      ;;
    done)
      vera=PASS
      serena=PASS
      maxg=PASS
      close=DONE
      ;;
  esac

  # shellcheck disable=SC2016
  local json
  json=$(jq -n \
    --arg phase "$phase" \
    --arg next "$next" \
    --arg reason "$reason" \
    --arg sha "$sha" \
    --arg vera "$vera" \
    --arg serena "$serena" \
    --arg maxg "$maxg" \
    --arg close "$close" \
    '{
      phase: $phase,
      next_step: $next,
      reason: $reason,
      head_sha: $sha,
      vera: {status: $vera},
      serena: {status: $serena},
      features: {},
      max_global: $maxg,
      close_prep: $close
    }')

  if [ -n "$out" ]; then
    printf '%s\n' "$json" > "$out"
  else
    printf '%s\n' "$json"
  fi
}

cmd_upsert() {
  exec bash "$HERE/isa-pipeline-dashboard.sh" upsert "$@"
}

cmd=${1-}
[ -n "$cmd" ] || die "commande requise (build-state|upsert)"
shift || true
case "$cmd" in
  build-state) cmd_build_state "$@" ;;
  upsert) cmd_upsert "$@" ;;
  *) die "commande inconnue : $cmd" ;;
esac
