#!/usr/bin/env bash
# Coupe opencode dès que l'agent a réellement fini, sans attendre le plafond de temps.
#
# Signal de fin fiable : /tmp/task_done.md présent avec une 1re ligne JSON valide
# ({"status":"pass"} ou {"status":"fail"}), c'est-à-dire le format déjà lu par la
# porte verdict. Une courte grâce laisse à l'agent le temps de finir l'écriture et
# le commit ; l'arrêt anticipé se déclenche aussi si le processus ne produit plus
# aucune sortie ni écriture après ce signal.
#
# Usage :
#   autostop-watch.sh --task-done FILE --pid-file FILE --flag FILE \
#     [--log FILE] [--live-log FILE] [--grace N] [--idle N] [--poll N]
#
# - Attend que --pid-file existe (processus opencode/timeout).
# - Tant que task_done.md n'est pas valide : ne touche à rien (le timeout normal
#   reste seul maître du plafond).
# - Dès que la 1re ligne est un JSON valide avec status pass/fail :
#     * grâce fixe --grace (défaut 45 s) pour terminer écriture + commit ;
#     * ou inactivité --idle (défaut 45 s) : plus de croissance du journal ni
#       d'écriture de task_done.md.
#   Au premier des deux, tue opencode (et ses enfants) et pose --flag.
# - Si le processus disparaît avant l'arrêt : exit 0 sans flag.
#
#   autostop-watch.sh --check FILE   même lecture, sans surveillance : 0 si le rapport est valide
set -euo pipefail

task_done=""
pid_file=""
flag=""
log=""
live_log=""
grace=45
idle=45
poll=5

check_only=0
while [ $# -gt 0 ]; do
  case "$1" in
    --task-done) task_done="${2-}"; shift 2 ;;
    --check) task_done="${2-}"; check_only=1; shift 2 ;;
    --pid-file) pid_file="${2-}"; shift 2 ;;
    --flag) flag="${2-}"; shift 2 ;;
    --log) log="${2-}"; shift 2 ;;
    --live-log) live_log="${2-}"; shift 2 ;;
    --grace) grace="${2-}"; shift 2 ;;
    --idle) idle="${2-}"; shift 2 ;;
    --poll) poll="${2-}"; shift 2 ;;
    -h|--help)
      sed -n '2,30p' "$0"
      exit 0
      ;;
    *)
      echo "autostop-watch: option inconnue : $1" >&2
      exit 2
      ;;
  esac
done

[ "$check_only" -eq 1 ] || [[ -n "$task_done" && -n "$pid_file" && -n "$flag" ]] \
  || { echo "autostop-watch: --task-done, --pid-file et --flag requis" >&2; exit 2; }
[[ "$grace" =~ ^[0-9]+$ && "$grace" -ge 1 ]] \
  || { echo "autostop-watch: --grace invalide (min 1)" >&2; exit 2; }
[[ "$idle" =~ ^[0-9]+$ && "$idle" -ge 1 ]] \
  || { echo "autostop-watch: --idle invalide (min 1)" >&2; exit 2; }
[[ "$poll" =~ ^[0-9]+$ && "$poll" -ge 1 ]] \
  || { echo "autostop-watch: --poll invalide" >&2; exit 2; }

[ "$check_only" -eq 1 ] || rm -f "$flag"

# 1re ligne = objet JSON avec un status pass/fail. Aucun repli : une ligne
# incomplète ou non JSON n'est pas un signal de fin.
task_done_valid() {
  [ -f "$task_done" ] || return 1
  python3 - "$task_done" <<'PY' 2>/dev/null
import json
import sys

try:
    with open(sys.argv[1], "r", encoding="utf-8", errors="replace") as f:
        first = f.readline().strip()
    data = json.loads(first)
except Exception:
    sys.exit(1)
sys.exit(0 if isinstance(data, dict) and data.get("status") in ("pass", "fail") else 1)
PY
}

if [ "$check_only" -eq 1 ]; then
  if task_done_valid; then exit 0; else exit 1; fi
fi

# Attendre le PID (démarrage opencode), sans dépasser grace + marge.
wait_deadline=$(( $(date +%s) + grace + 60 ))
pid=""
while [ -z "$pid" ]; do
  if [ -f "$pid_file" ]; then
    raw=$(tr -d ' \t\r\n' < "$pid_file" 2>/dev/null || true)
    if [[ "$raw" =~ ^[0-9]+$ ]] && kill -0 "$raw" 2>/dev/null; then
      pid="$raw"
      break
    fi
  fi
  [ "$(date +%s)" -lt "$wait_deadline" ] || exit 0
  sleep 1
done

stop_agent() { # $1 = raison
  local reason="$1"
  printf 'Autostop : %s (pid=%s)\n' "$reason" "$pid"
  if [ -n "$live_log" ]; then
    printf 'Autostop : %s (pid=%s)\n' "$reason" "$pid" >> "$live_log" || true
  fi
  : > "$flag"

  # Couper UNIQUEMENT le PID surveillé, ses enfants directs et son groupe de
  # processus (jamais le groupe courant du watchdog). Aucun pkill global par motif :
  # un autre `opencode run` (autre tentative, test) ne doit jamais être touché.
  local self_pgid pgid group_kill=0
  self_pgid=$(ps -o pgid= -p "$$" 2>/dev/null | tr -d ' \t' || true)
  pgid=$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' \t' || true)
  if [[ "$pgid" =~ ^[0-9]+$ ]] && [ "$pgid" -gt 1 ] && [ "$pgid" != "$self_pgid" ]; then
    group_kill=1
  fi
  pkill -TERM -P "$pid" 2>/dev/null || true
  kill -TERM "$pid" 2>/dev/null || true
  [ "$group_kill" -eq 0 ] || kill -TERM -- "-$pgid" 2>/dev/null || true
  sleep 2
  pkill -KILL -P "$pid" 2>/dev/null || true
  kill -KILL "$pid" 2>/dev/null || true
  [ "$group_kill" -eq 0 ] || kill -KILL -- "-$pgid" 2>/dev/null || true
  exit 0
}

signature() {
  {
    stat -c '%Y:%s' "$task_done" 2>/dev/null || printf '0:0'
    if [ -n "$log" ] && [ -f "$log" ]; then
      printf '|'
      stat -c '%Y:%s' "$log" 2>/dev/null || printf '0:0'
    fi
  } | tr -d '\n'
}

done_since=""
last_activity=""
prev_sig=""

while kill -0 "$pid" 2>/dev/null; do
  now=$(date +%s)
  if task_done_valid; then
    sig=$(signature)
    if [ -z "$done_since" ]; then
      done_since="$now"
      last_activity="$now"
      prev_sig="$sig"
    elif [ "$sig" != "$prev_sig" ]; then
      last_activity="$now"
      prev_sig="$sig"
    fi
    elapsed=$(( now - done_since ))
    inactive=$(( now - last_activity ))
    if [ "$elapsed" -ge "$grace" ]; then
      stop_agent "task_done.md valide, grâce ${grace}s écoulée"
    fi
    if [ "$inactive" -ge "$idle" ]; then
      stop_agent "task_done.md valide, inactivité ${idle}s"
    fi
  fi
  sleep "$poll"
  kill -0 "$pid" 2>/dev/null || exit 0
done

exit 0
