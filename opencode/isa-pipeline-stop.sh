#!/usr/bin/env bash
# Politique stop assembleur ISA (lot P4) — 124/137/limit/quota → stop propre, 0 relance auto.
#
#   isa-pipeline-stop.sh classify --rc N
#   isa-pipeline-stop.sh classify --status S
#   isa-pipeline-stop.sh mark-cell --state FILE --feature F --key K --status TIMEOUT|OOM|QUOTA
#   isa-pipeline-stop.sh mark-last-stop --state FILE --kind timeout|oom|quota|limit|retry-cap
#   isa-pipeline-stop.sh should-chain --stop-step S
#
# Codes / statuts :
#   124 | TIMEOUT | timeout → stop-timeout
#   137 | OOM | oom         → stop-oom
#   quota | limit | QUOTA   → stop-quota
#   retry-cap               → stop-retry-cap
#
# Jamais de merge, jamais de push main, jamais d'appel opencode.
# shellcheck disable=SC2015  # && || garde intentionnelle
set -euo pipefail

PROG=${0##*/}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

require_jq() { command -v jq >/dev/null 2>&1 || die "jq requis"; }

# stdout : stop-timeout|stop-oom|stop-quota|stop-retry-cap|unknown
cmd_classify() {
  local rc="" status=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --rc) rc=${2-}; shift 2 ;;
      --status) status=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "classify : option inconnue : $1" ;;
    esac
  done
  if [ -n "$rc" ]; then
    case "$rc" in
      124) printf 'stop-timeout\n'; return 0 ;;
      137) printf 'stop-oom\n'; return 0 ;;
      *) die "classify : rc non géré : $rc (124|137)" ;;
    esac
  fi
  [ -n "$status" ] || die "classify : --rc ou --status requis"
  local s=${status,,}
  case "$s" in
    timeout|124) printf 'stop-timeout\n' ;;
    oom|137) printf 'stop-oom\n' ;;
    quota|limit) printf 'stop-quota\n' ;;
    retry-cap|retry_cap) printf 'stop-retry-cap\n' ;;
    *) die "classify : status inconnu : $status" ;;
  esac
}

# Marque une cellule feature dans l'état (simulation timeout → cellule).
cmd_mark_cell() {
  local state="" feature="" key="" status=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --state) state=${2-}; shift 2 ;;
      --feature) feature=${2-}; shift 2 ;;
      --key) key=${2-}; shift 2 ;;
      --status) status=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "mark-cell : option inconnue : $1" ;;
    esac
  done
  [ -n "$state" ] && [ -f "$state" ] || die "mark-cell : --state fichier requis"
  [ -n "$feature" ] || die "mark-cell : --feature requis"
  [ -n "$key" ] || die "mark-cell : --key requis"
  [ -n "$status" ] || die "mark-cell : --status requis"
  local up=${status^^}
  case "$up" in
    TIMEOUT|OOM|QUOTA|LIMIT|BLOCK|PASS|PENDING) ;;
    *) die "mark-cell : status invalide : $status" ;;
  esac
  require_jq
  local tmp
  tmp=$(mktemp)
  jq --arg f "$feature" --arg k "$key" --arg s "$up" '
    .features = (.features // {})
    | .features[$f] = ((.features[$f] // {}) + {($k): $s})
  ' "$state" > "$tmp"
  mv "$tmp" "$state"
  printf 'marked feature=%s key=%s status=%s\n' "$feature" "$key" "$up"
}

cmd_mark_last_stop() {
  local state="" kind=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --state) state=${2-}; shift 2 ;;
      --kind) kind=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "mark-last-stop : option inconnue : $1" ;;
    esac
  done
  [ -n "$state" ] && [ -f "$state" ] || die "mark-last-stop : --state fichier requis"
  [ -n "$kind" ] || die "mark-last-stop : --kind requis"
  local k=${kind,,}
  case "$k" in
    timeout|oom|quota|limit|retry-cap|124|137) ;;
    *) die "mark-last-stop : kind invalide : $kind" ;;
  esac
  # Normalise codes numériques vers libellés état.
  case "$k" in
    124) k=timeout ;;
    137) k=oom ;;
  esac
  require_jq
  local tmp
  tmp=$(mktemp)
  jq --arg k "$k" '.last_stop = $k' "$state" > "$tmp"
  mv "$tmp" "$state"
  printf 'last_stop=%s\n' "$k"
}

# should-chain : exit 0 = oui (jamais pour stops), 1 = non. stdout yes|no.
cmd_should_chain() {
  local step=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --stop-step) step=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "should-chain : option inconnue : $1" ;;
    esac
  done
  [ -n "$step" ] || die "should-chain : --stop-step requis"
  case "$step" in
    stop-timeout|stop-oom|stop-quota|stop-retry-cap|done|error|pause-human)
      printf 'no reason=stop:%s\n' "$step"
      return 1
      ;;
    *)
      printf 'yes\n'
      return 0
      ;;
  esac
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift
case "$cmd" in
  classify) cmd_classify "$@" ;;
  mark-cell) cmd_mark_cell "$@" ;;
  mark-last-stop) cmd_mark_last_stop "$@" ;;
  should-chain) cmd_should_chain "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd (classify|mark-cell|mark-last-stop|should-chain)" ;;
esac
