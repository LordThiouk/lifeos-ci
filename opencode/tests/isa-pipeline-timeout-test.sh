#!/usr/bin/env bash
# Tests wrapper timeout P2 : early-exit, idle, soft PARTIAL vs DONE, reprise PARTIAL.
#   opencode/tests/isa-pipeline-timeout-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

TO="$root/isa-pipeline-timeout.sh"
chmod +x "$TO" "$root/quota.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- check-deliverable ---
printf '{"status":"pass"}\n' > "$tmp/bad.json"
if bash "$TO" check-deliverable --file "$tmp/bad.json" >/dev/null; then
  ko "pass sans complete=true ne doit pas valider"
fi
ok "deliverable pass sans complete → false"

printf '{"status":"pass","complete":true}\n' > "$tmp/good.json"
bash "$TO" check-deliverable --file "$tmp/good.json" >/dev/null || ko "complete+pass doit valider"
ok "deliverable complete+pass → true"

printf '{"status":"fail","complete":true}\n' > "$tmp/failok.json"
bash "$TO" check-deliverable --file "$tmp/failok.json" >/dev/null || ko "complete+fail (clôturé) doit valider"
ok "deliverable complete+fail → true"

# --- soft-verdict ---
out=$(bash "$TO" soft-verdict --deliverable "$tmp/good.json" --elapsed-sec 23 --soft-sec 23)
echo "$out" | grep -q 'verdict=DONE' || ko "soft+complete → DONE : $out"
echo "$out" | grep -q 'pass=false' || ko "pass=false obligatoire"
echo "$out" | grep -q 'isc_checked=false' || ko "isc_checked=false obligatoire"
ok "soft-verdict DONE si livrable complet"

out=$(bash "$TO" soft-verdict --deliverable "$tmp/bad.json" --elapsed-sec 23 --soft-sec 23)
echo "$out" | grep -q 'verdict=PARTIAL' || ko "soft sans complete → PARTIAL : $out"
echo "$out" | grep -q 'pass=false' || ko "PARTIAL pass=false"
echo "$out" | grep -q 'isc_checked=false' || ko "PARTIAL isc_checked=false"
ok "soft-verdict PARTIAL sans preuve"

if bash "$TO" soft-verdict --deliverable "$tmp/good.json" --elapsed-sec 10 --soft-sec 23 >/dev/null; then
  ko "avant soft → RUNNING (exit 1)"
fi
ok "soft-verdict avant seuil → RUNNING"

# --- checkpoint jamais PASS ---
bash "$TO" write-checkpoint --file "$tmp/cp.json" --cell c1 --verdict PARTIAL --note soft >/dev/null
python3 - "$tmp/cp.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["pass"] is False
assert d["isc_checked"] is False
assert d["verdict"] == "PARTIAL"
print("OK checkpoint")
PY
ok "checkpoint pass=false isc_checked=false"

# --- partial-resume max 2 ---
ps="$tmp/partial.json"
printf '{"partial":{}}\n' > "$ps"
bash "$TO" partial-resume --state "$ps" --cell cellA --max 2 >/dev/null || ko "0 → continue"
bash "$TO" partial-resume --state "$ps" --cell cellA --max 2 --record >/dev/null || ko "1 → continue"
# 2e record → cur=2 ≥ max → pause
if bash "$TO" partial-resume --state "$ps" --cell cellA --max 2 --record >/dev/null; then
  ko "2e PARTIAL doit pause"
fi
ok "partial-resume max 2 → pause + alerte"

# --- early-exit run ---
: > "$tmp/ee.log"
rm -f "$tmp/ee.pid" "$tmp/ee.done"
set +e
bash "$TO" run \
  --cmd "sleep 0.2; printf '{\"status\":\"pass\",\"complete\":true}\\n' > '$tmp/ee.done'; sleep 60" \
  --log "$tmp/ee.log" \
  --pid-file "$tmp/ee.pid" \
  --deliverable "$tmp/ee.done" \
  --timeout-sec 30 \
  --soft-sec 25 \
  --idle-sec 20 \
  --poll-sec 1 \
  --status-file "$tmp/ee.status" \
  --cell ee1
ee_rc=$?
set -e
[ "$ee_rc" -eq 0 ] || ko "early-exit rc=$ee_rc"
grep -q 'verdict=DONE' "$tmp/ee.status" || ko "early-exit status : $(cat "$tmp/ee.status")"
grep -q 'pass=false' "$tmp/ee.status" || ko "early-exit pass=false"
ok "run early-exit → DONE exit 0"

# --- idle watchdog → next model ---
cat > "$tmp/models.txt" <<'EOF'
# test
opencode/deepseek-v4.1-flash-free
opencode/big-pickle
EOF
: > "$tmp/idle.log"
set +e
bash "$TO" run \
  --cmd "printf 'start\\n'; sleep 60" \
  --log "$tmp/idle.log" \
  --pid-file "$tmp/idle.pid" \
  --deliverable "$tmp/idle.done" \
  --timeout-sec 30 \
  --soft-sec 25 \
  --idle-sec 3 \
  --poll-sec 1 \
  --models-file "$tmp/models.txt" \
  --model opencode/deepseek-v4.1-flash-free \
  --status-file "$tmp/idle.status" \
  --cell idle1
idle_rc=$?
set -e
[ "$idle_rc" -eq 75 ] || ko "idle rc attendu 75 (vu $idle_rc)"
grep -q 'verdict=IDLE' "$tmp/idle.status" || ko "idle status"
grep -q 'next_model=opencode/big-pickle' "$tmp/idle.status" || ko "next model : $(cat "$tmp/idle.status")"
ok "run idle watchdog → exit 75 + next model"

# --- soft-timeout PARTIAL (CI non rouge) ---
: > "$tmp/soft.log"
rm -f "$tmp/soft.done"
set +e
bash "$TO" run \
  --cmd "while true; do printf 'tick\\n'; sleep 1; done" \
  --log "$tmp/soft.log" \
  --pid-file "$tmp/soft.pid" \
  --deliverable "$tmp/soft.done" \
  --timeout-sec 20 \
  --soft-sec 3 \
  --idle-sec 30 \
  --poll-sec 1 \
  --checkpoint-file "$tmp/soft.cp.json" \
  --partial-state "$tmp/soft.partial.json" \
  --status-file "$tmp/soft.status" \
  --cell soft1
soft_rc=$?
set -e
[ "$soft_rc" -eq 0 ] || ko "PARTIAL soft doit exit 0 (CI non rouge), rc=$soft_rc"
grep -q 'verdict=PARTIAL' "$tmp/soft.status" || ko "soft PARTIAL status"
grep -q 'pass=false' "$tmp/soft.status" || ko "soft pass=false"
grep -q 'isc_checked=false' "$tmp/soft.status" || ko "soft isc_checked=false"
[ -f "$tmp/soft.cp.json" ] || ko "checkpoint absent"
ok "run soft-timeout → PARTIAL exit 0 + checkpoint"

echo "PASS isa-pipeline-timeout-test"
