#!/usr/bin/env bash
# Signaux processus cross-uid (agent dédié vs shell runner).
# Sourcé par silence-watch / autostop-watch.
#
#   proc_alive <pid>
#   proc_kill <SIGNAL> <pid>     # SIGNAL = TERM|KILL|…
#   proc_pkill_children <SIGNAL> <pid>
set -euo pipefail

proc_alive() {
  local p=$1
  [[ "$p" =~ ^[0-9]+$ ]] || return 1
  sudo -n kill -0 "$p" 2>/dev/null || kill -0 "$p" 2>/dev/null
}

proc_kill() {
  local sig=$1 p=$2
  [[ "$p" =~ ^[0-9]+$ ]] || return 0
  sudo -n kill "-${sig}" "$p" 2>/dev/null || kill "-${sig}" "$p" 2>/dev/null || true
}

proc_pkill_children() {
  local sig=$1 p=$2
  [[ "$p" =~ ^[0-9]+$ ]] || return 0
  sudo -n pkill "-${sig}" -P "$p" 2>/dev/null || pkill "-${sig}" -P "$p" 2>/dev/null || true
}
