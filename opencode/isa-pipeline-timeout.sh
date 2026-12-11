#!/usr/bin/env bash
# Wrapper timeout / watchdog / checkpoint (lot P2) — 4 mécanismes réutilisables.
#
#   isa-pipeline-timeout.sh check-deliverable --file F
#   isa-pipeline-timeout.sh soft-verdict --deliverable F --elapsed-sec E --soft-sec S
#   isa-pipeline-timeout.sh partial-resume --state F --cell ID [--max N] [--record]
#   isa-pipeline-timeout.sh write-checkpoint --file F --cell ID --verdict V [--sha S] [--note N]
#   isa-pipeline-timeout.sh next-model --models-file F --current M
#   isa-pipeline-timeout.sh run \
#     --cmd '…' --log L --pid-file P --deliverable D \
#     [--timeout-sec T] [--soft-sec S] [--idle-sec I] [--poll-sec N] \
#     [--models-file F] [--model M] [--checkpoint-file C] [--cell ID] \
#     [--partial-state PS] [--status-file SF] [--kill-bin K]
#
# Règles Papa :
#   1. Early-exit : livrable complet+valide → kill enfant, exit 0 (verdict=DONE)
#   2. Idle watchdog (défaut 240 s) sans écriture log → kill + next model (exit 75)
#   3. Soft-timeout (défaut timeout-5, ex. 23 min si 28) :
#        DONE si livrable complet ; sinon PARTIAL + checkpoint, exit 0 (CI non rouge)
#        jamais pass=true / jamais isc_checked=true sans preuve
#   4. Reprise PARTIAL max 2 / cellule puis pause (exit 76)
#
# Codes : 0 DONE|PARTIAL, 75 IDLE→next-model, 76 PAUSE (cap), 124 hard-timeout, 2 usage.
set -euo pipefail

PROG=${0##*/}
DEFAULT_IDLE_SEC=240
DEFAULT_TIMEOUT_SEC=$((28 * 60))
DEFAULT_SOFT_MARGIN_SEC=$((5 * 60))
DEFAULT_POLL_SEC=2
DEFAULT_PARTIAL_MAX=2
# exit codes
EC_IDLE=75
EC_PAUSE=76
EC_HARD=124

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

# Livrable complet+valide = 1re ligne JSON objet avec status pass|fail ET complete=true.
# Jamais un PASS inventé : complete doit être true explicitement.
deliverable_complete() {
  local f=${1-}
  [ -n "$f" ] && [ -f "$f" ] || return 1
  python3 - "$f" <<'PY' 2>/dev/null
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8", errors="replace") as h:
        first = h.readline().strip()
    data = json.loads(first)
except Exception:
    sys.exit(1)
if not isinstance(data, dict):
    sys.exit(1)
st = data.get("status")
complete = data.get("complete")
sys.exit(0 if st in ("pass", "fail") and complete is True else 1)
PY
}

cmd_check_deliverable() {
  local file=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --file) file=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "check-deliverable : option inconnue : $1" ;;
    esac
  done
  [ -n "$file" ] || die "check-deliverable : --file requis"
  if deliverable_complete "$file"; then
    printf 'complete=true\n'
    return 0
  fi
  printf 'complete=false\n'
  return 1
}

cmd_soft_verdict() {
  local deliv="" elapsed="" soft=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --deliverable) deliv=${2-}; shift 2 ;;
      --elapsed-sec) elapsed=${2-}; shift 2 ;;
      --soft-sec) soft=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "soft-verdict : option inconnue : $1" ;;
    esac
  done
  [[ "$elapsed" =~ ^[0-9]+$ ]] || die "soft-verdict : --elapsed-sec invalide"
  [[ "$soft" =~ ^[0-9]+$ ]] || die "soft-verdict : --soft-sec invalide"

  if [ "$elapsed" -lt "$soft" ]; then
    printf 'verdict=RUNNING pass=false isc_checked=false\n'
    return 1
  fi
  if [ -n "$deliv" ] && deliverable_complete "$deliv"; then
    # Preuve livrable → DONE (peut être status fail, mais clôturé).
    printf 'verdict=DONE pass=false isc_checked=false reason=deliverable_complete\n'
    return 0
  fi
  # PARTIAL : CI non rouge, jamais PASS / ISC cochée sans preuve.
  printf 'verdict=PARTIAL pass=false isc_checked=false reason=soft_timeout\n'
  return 0
}

cmd_write_checkpoint() {
  local file="" cell="" verdict="" sha="" note=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --file) file=${2-}; shift 2 ;;
      --cell) cell=${2-}; shift 2 ;;
      --verdict) verdict=${2-}; shift 2 ;;
      --sha) sha=${2-}; shift 2 ;;
      --note) note=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "write-checkpoint : option inconnue : $1" ;;
    esac
  done
  [ -n "$file" ] || die "write-checkpoint : --file requis"
  [ -n "$cell" ] || die "write-checkpoint : --cell requis"
  [ -n "$verdict" ] || die "write-checkpoint : --verdict requis"
  mkdir -p "$(dirname "$file")"
  # pass / isc_checked toujours false ici (preuve = autre mécanisme).
  python3 - "$file" "$cell" "$verdict" "${sha-}" "${note-}" <<'PY'
import json, os, sys, time
path, cell, verdict, sha, note = sys.argv[1:6]
data = {
    "cell": cell,
    "verdict": verdict,
    "pass": False,
    "isc_checked": False,
    "sha": sha or "",
    "note": note or "",
    "ts": int(time.time()),
}
os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
with open(path, "w", encoding="utf-8") as h:
    json.dump(data, h, indent=2, sort_keys=True)
    h.write("\n")
print("checkpoint=%s" % path)
PY
}

cmd_partial_resume() {
  local state="" cell="" max=$DEFAULT_PARTIAL_MAX record=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --state) state=${2-}; shift 2 ;;
      --cell) cell=${2-}; shift 2 ;;
      --max) max=${2-}; shift 2 ;;
      --record) record=1; shift ;;
      -h|--help) usage ;;
      *) die "partial-resume : option inconnue : $1" ;;
    esac
  done
  [ -n "$state" ] || die "partial-resume : --state requis"
  [ -n "$cell" ] || die "partial-resume : --cell requis"
  [[ "$max" =~ ^[0-9]+$ && "$max" -ge 1 ]] || die "partial-resume : --max invalide"
  command -v jq >/dev/null 2>&1 || die "jq requis"

  if [ ! -f "$state" ]; then
    printf '{"partial":{}}\n' > "$state"
  fi
  local cur
  cur=$(jq -r --arg c "$cell" '.partial[$c] // 0' "$state")
  [[ "$cur" =~ ^[0-9]+$ ]] || cur=0

  if [ "$record" -eq 1 ]; then
    cur=$((cur + 1))
    local tmp
    tmp=$(mktemp)
    jq --arg c "$cell" --argjson n "$cur" '
      .partial = (.partial // {})
      | .partial[$c] = $n
    ' "$state" > "$tmp"
    mv "$tmp" "$state"
  fi

  if [ "$cur" -ge "$max" ]; then
    printf 'pause partial=%s max=%s alert=pr\n' "$cur" "$max"
    return 1
  fi
  printf 'continue partial=%s remaining=%s\n' "$cur" "$((max - cur))"
  return 0
}

cmd_next_model() {
  local models="" current=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --models-file) models=${2-}; shift 2 ;;
      --current) current=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "next-model : option inconnue : $1" ;;
    esac
  done
  [ -n "$models" ] || die "next-model : --models-file requis"
  [ -f "$models" ] || die "next-model : --models-file requis"
  [ -n "$current" ] || die "next-model : --current requis"
  local HERE
  HERE=$(cd "$(dirname "$0")" && pwd)
  # Réutilise quota.sh next (exit 10 = modèle suivant sur stdout).
  set +e
  local out rc
  out=$("$HERE/quota.sh" next "$models" "$current" 2>/dev/null)
  rc=$?
  set -e
  case "$rc" in
    10)
      printf '%s\n' "$out"
      return 0
      ;;
    20)
      printf 'none\n'
      return 1
      ;;
    0)
      # Pas de quota détecté : on avance quand même au modèle suivant pour idle.
      local list found=0 next=""
      list=$("$HERE/quota.sh" list "$models")
      while IFS= read -r m; do
        [ -n "$m" ] || continue
        if [ "$found" -eq 1 ]; then
          next=$m
          break
        fi
        [ "$m" = "$current" ] && found=1
      done <<< "$list"
      if [ -n "$next" ]; then
        printf '%s\n' "$next"
        return 0
      fi
      printf 'none\n'
      return 1
      ;;
    *)
      die "next-model : quota.sh rc=$rc"
      ;;
  esac
}

kill_tree() {
  local pid=$1
  local kill_bin=${KILL_BIN:-kill}
  [ -n "$pid" ] || return 0
  # Enfants d'abord.
  local kids
  kids=$(ps -o pid= --ppid "$pid" 2>/dev/null | tr -d ' ' || true)
  local k
  for k in $kids; do
    kill_tree "$k"
  done
  "$kill_bin" -TERM "$pid" 2>/dev/null || true
}

size_of() {
  local f=$1 s
  s=$(wc -c < "$f" 2>/dev/null | tr -d ' \t' || echo 0)
  [[ "$s" =~ ^[0-9]+$ ]] || s=0
  printf '%s\n' "$s"
}

write_status() {
  local sf=$1
  shift
  {
    printf 'pass=false\n'
    printf 'isc_checked=false\n'
    local kv
    for kv in "$@"; do
      printf '%s\n' "$kv"
    done
  } > "$sf"
}

cmd_run() {
  local cmd="" log="" pid_file="" deliverable="" 
  local timeout_sec=$DEFAULT_TIMEOUT_SEC soft_sec="" idle_sec=$DEFAULT_IDLE_SEC poll_sec=$DEFAULT_POLL_SEC
  local models_file="" model="" checkpoint_file="" cell="cell"
  local partial_state="" status_file=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --cmd) cmd=${2-}; shift 2 ;;
      --log) log=${2-}; shift 2 ;;
      --pid-file) pid_file=${2-}; shift 2 ;;
      --deliverable) deliverable=${2-}; shift 2 ;;
      --timeout-sec) timeout_sec=${2-}; shift 2 ;;
      --soft-sec) soft_sec=${2-}; shift 2 ;;
      --idle-sec) idle_sec=${2-}; shift 2 ;;
      --poll-sec) poll_sec=${2-}; shift 2 ;;
      --models-file) models_file=${2-}; shift 2 ;;
      --model) model=${2-}; shift 2 ;;
      --checkpoint-file) checkpoint_file=${2-}; shift 2 ;;
      --cell) cell=${2-}; shift 2 ;;
      --partial-state) partial_state=${2-}; shift 2 ;;
      --status-file) status_file=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "run : option inconnue : $1" ;;
    esac
  done
  [ -n "$cmd" ] || die "run : --cmd requis"
  [ -n "$log" ] || die "run : --log requis"
  [ -n "$pid_file" ] || die "run : --pid-file requis"
  [ -n "$deliverable" ] || die "run : --deliverable requis"
  [[ "$timeout_sec" =~ ^[0-9]+$ && "$timeout_sec" -ge 1 ]] || die "run : --timeout-sec invalide"
  [[ "$idle_sec" =~ ^[0-9]+$ && "$idle_sec" -ge 1 ]] || die "run : --idle-sec invalide"
  [[ "$poll_sec" =~ ^[0-9]+$ && "$poll_sec" -ge 1 ]] || die "run : --poll-sec invalide"
  if [ -z "$soft_sec" ]; then
    soft_sec=$((timeout_sec - DEFAULT_SOFT_MARGIN_SEC))
    if [ "$soft_sec" -lt 1 ]; then soft_sec=1; fi
  fi
  [[ "$soft_sec" =~ ^[0-9]+$ ]] || die "run : --soft-sec invalide"
  if [ -z "$status_file" ]; then
    status_file="${log}.status"
  fi
  : > "$log"
  rm -f "$pid_file"

  # Cap reprise PARTIAL avant lancement.
  if [ -n "$partial_state" ]; then
    if ! cmd_partial_resume --state "$partial_state" --cell "$cell" >/dev/null; then
      write_status "$status_file" "verdict=PAUSE" "reason=partial_cap"
      printf 'PAUSE partial cap atteint pour cell=%s\n' "$cell" >&2
      return "$EC_PAUSE"
    fi
  fi

  # Lance la commande en arrière-plan ; PID dans pid-file (oc-wrap style).
  bash -c "echo \$\$ > \"\$1\"; shift; exec \"\$@\"" _ "$pid_file" bash -c "$cmd" >> "$log" 2>&1 &
  local child=$!
  # Attendre pid-file.
  local wait_i=0
  while [ ! -f "$pid_file" ] && [ "$wait_i" -lt 50 ]; do
    sleep 0.1
    wait_i=$((wait_i + 1))
  done
  local pid
  pid=$(tr -d ' \t\r\n' < "$pid_file" 2>/dev/null || true)
  [[ "$pid" =~ ^[0-9]+$ ]] || pid=$child

  local t0
  t0=$(date +%s)
  local last_size stagnant_since
  last_size=$(size_of "$log")
  stagnant_since=$t0
  local soft_fired=0

  while kill -0 "$pid" 2>/dev/null; do
    local now elapsed
    now=$(date +%s)
    elapsed=$((now - t0))

    # 1. Early-exit
    if deliverable_complete "$deliverable"; then
      kill_tree "$pid"
      wait "$child" 2>/dev/null || true
      write_status "$status_file" "verdict=DONE" "reason=early_exit"
      printf 'DONE early-exit\n'
      return 0
    fi

    # 2. Idle watchdog
    local sz
    sz=$(size_of "$log")
    if [ "$sz" -gt "$last_size" ]; then
      last_size=$sz
      stagnant_since=$now
    elif [ $((now - stagnant_since)) -ge "$idle_sec" ]; then
      kill_tree "$pid"
      wait "$child" 2>/dev/null || true
      local next="none"
      if [ -n "$models_file" ] && [ -n "$model" ]; then
        next=$(cmd_next_model --models-file "$models_file" --current "$model" 2>/dev/null || echo none)
      fi
      write_status "$status_file" "verdict=IDLE" "reason=idle_watchdog" "next_model=$next" "remaining_sec=$((timeout_sec - elapsed))"
      printf 'IDLE next_model=%s remaining_sec=%s\n' "$next" "$((timeout_sec - elapsed))"
      return "$EC_IDLE"
    fi

    # 3. Soft-timeout
    if [ "$soft_fired" -eq 0 ] && [ "$elapsed" -ge "$soft_sec" ]; then
      soft_fired=1
      if deliverable_complete "$deliverable"; then
        kill_tree "$pid"
        wait "$child" 2>/dev/null || true
        write_status "$status_file" "verdict=DONE" "reason=soft_timeout_complete"
        printf 'DONE soft-timeout+complete\n'
        return 0
      fi
      kill_tree "$pid"
      wait "$child" 2>/dev/null || true
      if [ -n "$checkpoint_file" ]; then
        cmd_write_checkpoint --file "$checkpoint_file" --cell "$cell" --verdict PARTIAL --note "soft-timeout ${elapsed}s"
      fi
      if [ -n "$partial_state" ]; then
        cmd_partial_resume --state "$partial_state" --cell "$cell" --record >/dev/null || true
        if ! cmd_partial_resume --state "$partial_state" --cell "$cell" >/dev/null; then
          write_status "$status_file" "verdict=PAUSE" "reason=partial_cap_after_soft"
          printf 'PAUSE after PARTIAL soft-timeout\n'
          return "$EC_PAUSE"
        fi
      fi
      write_status "$status_file" "verdict=PARTIAL" "reason=soft_timeout"
      printf 'PARTIAL soft-timeout (CI non rouge, pass=false)\n'
      return 0
    fi

    # Hard timeout
    if [ "$elapsed" -ge "$timeout_sec" ]; then
      kill_tree "$pid"
      wait "$child" 2>/dev/null || true
      write_status "$status_file" "verdict=TIMEOUT" "reason=hard_timeout"
      printf 'TIMEOUT hard\n' >&2
      return "$EC_HARD"
    fi

    sleep "$poll_sec"
  done

  wait "$child" 2>/dev/null || true
  # Processus terminé naturellement.
  if deliverable_complete "$deliverable"; then
    write_status "$status_file" "verdict=DONE" "reason=exit_complete"
    printf 'DONE natural-exit\n'
    return 0
  fi
  write_status "$status_file" "verdict=PARTIAL" "reason=exit_incomplete"
  if [ -n "$checkpoint_file" ]; then
    cmd_write_checkpoint --file "$checkpoint_file" --cell "$cell" --verdict PARTIAL --note "natural exit incomplete"
  fi
  printf 'PARTIAL natural-exit incomplete (pass=false)\n'
  return 0
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift
case "$cmd" in
  check-deliverable) cmd_check_deliverable "$@" ;;
  soft-verdict) cmd_soft_verdict "$@" ;;
  write-checkpoint) cmd_write_checkpoint "$@" ;;
  partial-resume) cmd_partial_resume "$@" ;;
  next-model) cmd_next_model "$@" ;;
  run) cmd_run "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd" ;;
esac
