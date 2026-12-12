#!/usr/bin/env bash
# Tests refresh dash (Bug B) — build-state déterministe.
#   opencode/tests/isa-pipeline-dash-refresh-test.sh
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
R="$root/isa-pipeline-dash-refresh.sh"
[ -x "$R" ] || chmod +x "$R"

ok() { printf 'OK   %s\n' "$*"; }
ko() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- max-global BLOCK → phase max-global, next=max-global, max_global=BLOCK ---
bash "$R" build-state \
  --step max-global --brick-status error --advance-next pause-human \
  --head-sha abc123 --reason "préflight codes 2,3" --out "$tmp/s1.json"
jq -e '.phase == "max-global"' "$tmp/s1.json" >/dev/null || ko "phase max-global"
jq -e '.next_step == "max-global"' "$tmp/s1.json" >/dev/null || ko "échec : next reste max-global"
jq -e '.max_global == "BLOCK"' "$tmp/s1.json" >/dev/null || ko "max_global BLOCK"
jq -e '.vera.status == "PASS"' "$tmp/s1.json" >/dev/null || ko "vera PASS après max-global"
ok "max-global error → dash BLOCK (pas pause-human figé)"

# --- build-parallel ok → chain verify ---
bash "$R" build-state \
  --step build-parallel --brick-status ok --advance-next verify-parallel \
  --out "$tmp/s2.json"
jq -e '.phase == "build-parallel"' "$tmp/s2.json" >/dev/null || ko "phase build"
jq -e '.next_step == "verify-parallel"' "$tmp/s2.json" >/dev/null || ko "next verify"
jq -e '.max_global == "PENDING"' "$tmp/s2.json" >/dev/null || ko "max_global PENDING"
ok "build-parallel ok → next verify-parallel"

# --- verify-parallel ok → max-parallel ---
bash "$R" build-state \
  --step verify-parallel --brick-status ok --advance-next max-parallel \
  --out "$tmp/s3.json"
jq -e '.phase == "verify-parallel" and .next_step == "max-parallel"' "$tmp/s3.json" >/dev/null \
  || ko "verify → max"
ok "verify-parallel ok → next max-parallel"

# --- max-parallel ok → max-global ---
bash "$R" build-state \
  --step max-parallel --brick-status ok --advance-next max-global \
  --out "$tmp/s4.json"
jq -e '.phase == "max-parallel" and .next_step == "max-global"' "$tmp/s4.json" >/dev/null \
  || ko "max-parallel → max-global"
ok "max-parallel ok → next max-global"

# --- pause-human ---
bash "$R" build-state \
  --step pause-human --brick-status ok --advance-next pause-human \
  --out "$tmp/s5.json"
jq -e '.phase == "pause-human" and .next_step == "pause-human"' "$tmp/s5.json" >/dev/null \
  || ko "pause-human"
ok "pause-human reste pause-human"

# --- timeout ---
bash "$R" build-state \
  --step build-parallel --brick-status timeout --advance-next verify-parallel \
  --out "$tmp/s6.json"
jq -e '.next_step == "build-parallel"' "$tmp/s6.json" >/dev/null || ko "timeout : next = step"
ok "timeout → next reste sur l'étape échouée"

# --- wiring isa-pipeline.yml : collect-status appelle dash-refresh ---
wf=$(cd "$root/.." && pwd)/.github/workflows/isa-pipeline.yml
grep -Fq 'isa-pipeline-dash-refresh.sh' "$wf" || ko "isa-pipeline.yml doit appeler dash-refresh"
grep -Fq 'Rafraîchir dash PR' "$wf" || ko "step dash manquant dans collect-status"
ok "isa-pipeline.yml branche dash-refresh dans collect-status"

echo "PASS isa-pipeline-dash-refresh-test"
