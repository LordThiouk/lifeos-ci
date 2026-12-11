#!/usr/bin/env bash
# Tests politique stop P4 (124/137/quota → stop + cellule, 0 chaînage).
#   opencode/tests/isa-pipeline-stop-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

STOP="$root/isa-pipeline-stop.sh"
R="$root/isa-pipeline-router.sh"
ADV="$root/isa-pipeline-advance.sh"
[ -x "$STOP" ] || chmod +x "$STOP" "$R" "$ADV"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- classify rc ---
[ "$(bash "$STOP" classify --rc 124)" = stop-timeout ] || ko "rc 124"
ok "classify rc 124 → stop-timeout"
[ "$(bash "$STOP" classify --rc 137)" = stop-oom ] || ko "rc 137"
ok "classify rc 137 → stop-oom"

# --- classify status ---
[ "$(bash "$STOP" classify --status timeout)" = stop-timeout ] || ko "status timeout"
[ "$(bash "$STOP" classify --status TIMEOUT)" = stop-timeout ] || ko "status TIMEOUT"
[ "$(bash "$STOP" classify --status oom)" = stop-oom ] || ko "status oom"
[ "$(bash "$STOP" classify --status quota)" = stop-quota ] || ko "status quota"
[ "$(bash "$STOP" classify --status limit)" = stop-quota ] || ko "status limit"
[ "$(bash "$STOP" classify --status retry-cap)" = stop-retry-cap ] || ko "status retry-cap"
ok "classify status → stops"

# --- should-chain refuse stops + done ---
for s in stop-timeout stop-oom stop-quota stop-retry-cap done pause-human error; do
  if bash "$STOP" should-chain --stop-step "$s" >/dev/null; then
    ko "should-chain doit refuser $s"
  fi
done
ok "should-chain refuse stops/done"

# --- simulation timeout → cellule + last_stop → routeur stop-timeout ---
ISA="$tmp/ISA.md"
cat > "$ISA" <<'EOF'
## Features

### F1 · Alpha

- [x] ISC-A1: a1 [app: x]
- [x] ISC-A2: a2 [app: x]
- [ ] ISC-A3: a3 [app: x]

### F2 · Beta

- [x] ISC-B1: b1 [app: x]
- [x] ISC-B2: b2 [app: x]
- [ ] ISC-B3: b3 [app: x]

### F3 · Gamma

- [ ] ISC-C1: c1 [app: x]
- [ ] ISC-C2: c2 [app: x]
- [ ] ISC-C3: c3 [app: x]
EOF

state="$tmp/state.json"
printf '%s\n' '{"head_sha":"abc","vera":{"status":"PASS","sha":"abc"},"serena":{"status":"PASS","sha":"abc"},"features":{}}' > "$state"

bash "$STOP" mark-cell --state "$state" --feature F1 --key build --status TIMEOUT >/dev/null
[ "$(jq -r '.features.F1.build' "$state")" = TIMEOUT ] || ko "cellule build TIMEOUT"
ok "mark-cell TIMEOUT"

bash "$STOP" mark-last-stop --state "$state" --kind 124 >/dev/null
[ "$(jq -r '.last_stop' "$state")" = timeout ] || ko "last_stop=timeout après 124"
ok "mark-last-stop 124 → timeout"

out=$("$R" decide --isa "$ISA" --state "$state" --branch feature/p4 --head-sha abc --max-parallel 2)
[ "$(printf '%s' "$out" | jq -r '.next_step')" = stop-timeout ] || ko "routeur stop-timeout : $out"
[ "$(printf '%s' "$out" | jq -r '.llm')" = false ] || ko "llm false"
ok "simulation 124 → stop-timeout (0 chaînage)"

if bash "$ADV" should-advance --status timeout --next-step vera >/dev/null; then
  ko "advance ne doit pas chaîner sur status=timeout"
fi
if bash "$ADV" should-advance --status ok --next-step stop-timeout >/dev/null; then
  ko "advance ne doit pas chaîner sur next=stop-timeout"
fi
ok "advance refuse timeout / stop-timeout"

# --- simulation OOM ---
state2="$tmp/state-oom.json"
printf '%s\n' '{"head_sha":"abc","vera":{"status":"OOM"}}' > "$state2"
out=$("$R" decide --isa "$ISA" --state "$state2" --branch feature/p4 --head-sha abc)
[ "$(printf '%s' "$out" | jq -r '.next_step')" = stop-oom ] || ko "vera OOM → stop-oom : $out"
ok "simulation OOM → stop-oom"

bash "$STOP" mark-last-stop --state "$state2" --kind 137 >/dev/null
out=$("$R" decide --isa "$ISA" --state "$state2" --branch feature/p4 --head-sha abc)
[ "$(printf '%s' "$out" | jq -r '.next_step')" = stop-oom ] || ko "last_stop 137 → stop-oom : $out"
ok "last_stop 137 → stop-oom"

echo "PASS isa-pipeline-stop-test"
