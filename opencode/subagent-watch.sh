#!/usr/bin/env bash
# Suivi en direct des sous-agents opencode (sessions enfants + appels d'outils).
# Lit la base de sessions d'opencode (agent-trace.py delta), masque chaque nouveauté
# avec redact-log.sh, puis l'ajoute au journal en direct PRIVÉ
# lu par livelog.sh. La sortie standard est publique : elle ne porte que des compteurs par
# agent (public-log.sh), jamais une commande ni un texte. N'écrit QUE lorsqu'il y a du nouveau : un agent muet reste muet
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
# shellcheck source=opencode/public-log.sh
. "$here/public-log.sh"
PUB_STEP="" PUB_SUMMARY=""
work=$(mktemp -d "${sdir:-${TMPDIR:-/tmp}}/subagent-watch.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 0' TERM INT

one_pass() {
  python3 -I "$here/agent-trace.py" delta --home "$home" --state "$work/state.json" \
    --since-ms "$since_ms" --counts "$work/counts" > "$work/raw" 2>/dev/null || return 0
  if [ -s "$work/counts" ] && ! cmp -s "$work/counts" "$work/counts.last"; then
    cp "$work/counts" "$work/counts.last"
    while IFS=$'\t' read -r agent sessions tools errors; do
      pub "agent=$agent" "sessions=$sessions" "outils=$tools" "erreurs=$errors"
    done < "$work/counts"
  fi
  [ -s "$work/raw" ] || return 0
  if OC_ISA_KEY_FILE="$key" bash "$redact" "$work/raw" "$work/red" 2>/dev/null && [ -s "$work/red" ]; then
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
