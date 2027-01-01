#!/usr/bin/env bash
# Coupe un processus muet après N s sans croissance du journal.
#   opencode/tests/silence-watch-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

SW="$here/silence-watch.sh"
[ -x "$SW" ] || ko "silence-watch.sh manquant ou non exécutable"

T=$(mktemp -d)
trap 'rm -rf "$T"; kill "$victim" 2>/dev/null || true; kill "$watch" 2>/dev/null || true' EXIT

log="$T/out.log"
pidf="$T/oc.pid"
flag="$T/silence.flag"
live="$T/live.log"
: > "$log"

# Victime : processus long qui n'écrit rien après un banner.
# $$ dans ( ) reste le PID du script parent — utiliser BASHPID.
(
  echo "$BASHPID" > "$pidf"
  printf 'banner\n' >> "$log"
  sleep 120
) &
victim=$!

start=$(date +%s)
bash "$SW" \
  --log "$log" \
  --pid-file "$pidf" \
  --flag "$flag" \
  --live-log "$live" \
  --sec 5 \
  --poll 1 \
  --grace 1 &
watch=$!
wait "$watch"
elapsed=$(( $(date +%s) - start ))

[ -f "$flag" ] || ko "flag silence absent après stagnation"
# Doit couper bien avant les 120 s de sleep.
[ "$elapsed" -lt 40 ] || ko "coupure trop lente (${elapsed}s)"
# La victime doit être morte (ou mourante).
sleep 1
if kill -0 "$victim" 2>/dev/null; then
  ko "processus victime encore vivant après silence-watch"
fi
grep -q 'Silence 5s' "$live" || ko "message silence absent du live-log"

ok "silence-watch coupe un processus muet en <40s (elapsed=${elapsed}s)"

# --- 2. descendant actif (test long) : ne pas couper avant la fin du descendant -------------
T2=$(mktemp -d)
trap 'rm -rf "$T" "$T2"; kill "$victim" "$victim2" "$child2" "$watch" "$watch2" 2>/dev/null || true' EXIT
log2="$T2/out.log"
pidf2="$T2/oc.pid"
flag2="$T2/silence.flag"
live2="$T2/live.log"
: > "$log2"

(
  echo "$BASHPID" > "$pidf2"
  printf 'banner\n' >> "$log2"
  # simule un test long actif (CPU/travail) sans sortie log opencode
  bash -c 'while true; do :; done' &
  child=$!
  echo "$child" > "$T2/child.pid"
  sleep 120
) &
victim2=$!

bash "$SW" \
  --log "$log2" \
  --pid-file "$pidf2" \
  --flag "$flag2" \
  --live-log "$live2" \
  --sec 5 \
  --poll 1 \
  --grace 1 &
watch2=$!

sleep 8
if [ -f "$flag2" ]; then
  ko "silence-watch a coupé alors qu'un descendant actif tourne encore"
fi
# arrêter le descendant actif puis vérifier que le watchdog coupe ensuite
child2=$(cat "$T2/child.pid" 2>/dev/null || true)
[ -n "$child2" ] && kill -TERM "$child2" 2>/dev/null || true
wait "$watch2" 2>/dev/null || true
[ -f "$flag2" ] || ko "silence-watch n'a pas coupé après fin du descendant actif"
grep -q 'Silence 5s' "$live2" || ko "message silence absent (cas descendant actif)"
ok "silence-watch ne coupe pas pendant descendant actif, puis coupe après fin"

echo "PASS silence-watch"
