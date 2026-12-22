#!/usr/bin/env bash
# Suivi en direct des sous-agents opencode (sessions enfants + appels d'outils).
# Lit la base de sessions d'opencode (agent-trace.py delta), masque chaque nouveauté
# avec redact-log.sh, puis l'affiche (sortie du step) et l'ajoute au journal en direct
# lu par livelog.sh. N'écrit QUE lorsqu'il y a du nouveau : un agent muet reste muet
# (le watchdog de silence n'est jamais trompé). Si le masquage échoue, rien n'est écrit.
#   subagent-watch.sh --home DIR --live-log FILE --redact SCRIPT [--since-ms N]
#                     [--poll SEC] [--state-dir DIR] [--key-file FILE]
set +x
set -uo pipefail

home="" live="" redact="" since_ms=0 poll=20 sdir="" key="/dev/null"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --home) home="${2-}"; shift 2 ;;
    --live-log) live="${2-}"; shift 2 ;;
    --redact) redact="${2-}"; shift 2 ;;
    --since-ms) since_ms="${2-}"; shift 2 ;;
    --poll) poll="${2-}"; shift 2 ;;
    --state-dir) sdir="${2-}"; shift 2 ;;
    --key-file) key="${2-}"; shift 2 ;;
    *) echo "subagent-watch: option inconnue : $1" >&2; exit 2 ;;
  esac
done
[ -n "$home" ] && [ -n "$live" ] && [ -f "$redact" ] \
  || { echo "usage: subagent-watch.sh --home DIR --live-log FILE --redact SCRIPT" >&2; exit 2; }
[[ "$since_ms" =~ ^[0-9]{1,16}$ ]] || since_ms=0
[[ "$poll" =~ ^[0-9]{1,4}$ && "$poll" -ge 1 ]] || poll=20
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
work=$(mktemp -d "${sdir:-${TMPDIR:-/tmp}}/subagent-watch.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 0' TERM INT

one_pass() {
  python3 -I "$here/agent-trace.py" delta --home "$home" --state "$work/state.json" \
    --since-ms "$since_ms" > "$work/raw" 2>/dev/null || return 0
  [ -s "$work/raw" ] || return 0
  if OC_ISA_KEY_FILE="$key" bash "$redact" "$work/raw" "$work/red" 2>/dev/null && [ -s "$work/red" ]; then
    cat "$work/red"
    cat "$work/red" >> "$live" 2>/dev/null || true
  fi
}

if [ "${SUBAGENT_WATCH_ONCE:-0}" = 1 ]; then
  one_pass
  exit 0
fi
while true; do
  one_pass
  sleep "$poll" &
  wait $!
done
