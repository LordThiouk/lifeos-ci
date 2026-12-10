#!/usr/bin/env bash
# Tests porte cache lot A′ : reject-cache-hit.sh + branchement workflows.
# - verify servi par cache (model=cache) → rejeté
# - verify réel (model≠cache) → accepté
# - build n'active pas la porte (cache toujours permis)
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
R="$HERE/../reject-cache-hit.sh"
WF="$HERE/../../.github/workflows"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# --- 1. script : cache hit rejeté ---
out=$(bash "$R" --enabled true --model cache 2>&1); rc=$?
eq "$rc" "1" "1a model=cache + enabled → code 1"
printf '%s' "$out" | grep -q '^BLOCK model=cache' && ok "1b BLOCK model=cache" || ko "1b [$out]"

printf 'status=ok\nmodel=cache\nrc=0\n' > "$T/cached-result"
out=$(bash "$R" --enabled true --model opencode/ignored --oc-result "$T/cached-result" 2>&1); rc=$?
eq "$rc" "1" "1c oc-result model=cache → code 1"
printf '%s' "$out" | grep -q '^BLOCK model=cache' && ok "1d oc-result → BLOCK" || ko "1d [$out]"

# --- 2. script : verify réel accepté ---
out=$(bash "$R" --enabled true --model opencode/deepseek-v4.1-flash-free); rc=$?
eq "$rc" "0" "2a model réel → code 0"
eq "$out" "PASS" "2b model réel → PASS"

printf 'status=ok\nmodel=opencode/deepseek-v4.1-flash-free\nrc=0\n' > "$T/real-result"
out=$(bash "$R" --enabled true --oc-result "$T/real-result"); rc=$?
eq "$rc" "0" "2c oc-result réel → code 0"
eq "$out" "PASS" "2d oc-result réel → PASS"

# --- 3. script : porte inactive → PASS même si cache ---
out=$(bash "$R" --enabled false --model cache); rc=$?
eq "$rc" "0" "3a enabled=false + cache → code 0"
eq "$out" "PASS" "3b enabled=false + cache → PASS"
out=$(bash "$R" --model cache); rc=$?
eq "$rc" "0" "3c enabled omis + cache → PASS (porte inactive)"

# --- 4. workflows : vera/verify/max forcent no_cache + reject ; build non ---
python3 - "$WF" <<'PY' || exit 1
import sys
from pathlib import Path
import yaml

wf = Path(sys.argv[1])

def load(name):
    return yaml.safe_load((wf / name).read_text())

# _agent-run input + step + cache condition
run = load("_agent-run.yml")
inputs = run[True]["workflow_call"]["inputs"]
assert "reject_cache_hit" in inputs, "_agent-run sans reject_cache_hit"
assert inputs["reject_cache_hit"]["type"] == "boolean"
assert inputs["reject_cache_hit"]["default"] is False
env = run["jobs"]["run"]["env"]
assert env.get("REJECT_CACHE_HIT") == "${{ inputs.reject_cache_hit }}"
steps = run["jobs"]["run"]["steps"]
names = [s.get("name", "") for s in steps]
assert any("Porte reject cache hit" in n for n in names), "step porte cache absent"
cache_step = next(s for s in steps if "Charger le cache des verdicts" in s.get("name", ""))
assert "REJECT_CACHE_HIT" in cache_step["run"], "cache step n'ignore pas reject_cache_hit"
gate = next(s for s in steps if s.get("name") == "Porte reject cache hit")
assert "reject-cache-hit.sh" in gate["run"]
assert "inputs.reject_cache_hit" in str(gate.get("if", ""))

forced = {
    "fr-plan-vera.yml": "vera",
    "fr-close-max.yml": "max",
    "fr-verify-code-review.yml": "code-review",
    "fr-verify-silas.yml": "silas",
    "fr-verify-forge-audit.yml": "forge-audit",
}
for name in forced:
    w = load(name)
    with_run = w["jobs"]["run"]["with"]
    assert with_run.get("no_cache") is True, "%s no_cache non forcé" % name
    assert with_run.get("reject_cache_hit") is True, "%s reject_cache_hit non forcé" % name

builds = [
    "fr-build-aditi-ui.yml",
    "fr-build-engineer.yml",
    "fr-build-anvil.yml",
    "fr-build-forge-code.yml",
    "fr-plan-serena.yml",
]
for name in builds:
    w = load(name)
    with_run = w["jobs"]["run"]["with"]
    assert "reject_cache_hit" not in with_run, "%s ne doit pas forcer reject_cache_hit" % name
    assert with_run.get("no_cache") in (None, False, "${{ inputs.no_cache }}"), \
        "%s ne doit pas forcer no_cache" % name

# fr-fullrun propage no_cache:true aux verify
full = load("fr-fullrun.yml")
for job in ("code_review", "forge_audit", "silas"):
    assert full["jobs"][job]["with"].get("no_cache") is True, \
        "fr-fullrun/%s sans no_cache:true" % job

print("OK   workflows porte cache : vera/verify/max forcés ; build/serena sans porte")
PY
ok "4a YAML vera/verify/max forcés, build cache permis"

# --- 5. simulation bout-en-bout locale (oc-result) ---
# verify servi par cache → rejeté
printf 'status=ok\nmodel=cache\nrc=0\n' > "$T/oc-result"
printf '{"status":"pass"}\n' > "$T/task-done"
out=$(bash "$R" --enabled true --oc-result "$T/oc-result" 2>&1); rc=$?
eq "$rc" "1" "5a simu cache hit → rejeté"
# verify réel → accepté par la porte cache (la porte statut verify reste séparée)
printf 'status=ok\nmodel=opencode/gpt-test-free\nrc=0\n' > "$T/oc-result"
out=$(bash "$R" --enabled true --oc-result "$T/oc-result"); rc=$?
eq "$rc" "0" "5b simu verify réel → porte cache PASS"
# build : porte inactive (enabled false) même si un artefact cache existait
printf 'status=ok\nmodel=cache\nrc=0\n' > "$T/oc-result"
out=$(bash "$R" --enabled false --oc-result "$T/oc-result"); rc=$?
eq "$rc" "0" "5c simu build (porte off) → cache permis"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
