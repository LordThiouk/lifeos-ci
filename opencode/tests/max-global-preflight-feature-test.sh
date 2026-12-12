#!/usr/bin/env bash
# Bug A — Max global : feature="" (prompt) + preflight_feature=F1+F2 (porte).
#   opencode/tests/max-global-preflight-feature-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

ok() { printf 'OK   %s\n' "$*"; }
ko() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

agent="$here/.github/workflows/_agent-run.yml"
close="$here/.github/workflows/fr-close-max.yml"
maxp="$here/.github/workflows/fr-max-parallel.yml"

[ -f "$agent" ] && [ -f "$close" ] && [ -f "$maxp" ] || ko "workflows absents"

python3 - "$agent" "$close" "$maxp" <<'PY' || exit 1
import sys
import yaml

agent_path, close_path, max_path = sys.argv[1:4]
agent = yaml.safe_load(open(agent_path))
close = yaml.safe_load(open(close_path))
maxp = yaml.safe_load(open(max_path))

def on_block(doc):
    return doc.get(True) or doc.get("on")

# _agent-run : input preflight_feature + env PREFLIGHT_FEATURE
ain = on_block(agent)["workflow_call"]["inputs"]
assert "preflight_feature" in ain, "preflight_feature manquant dans _agent-run"
env = agent["jobs"]["run"]["env"]
assert env.get("PREFLIGHT_FEATURE") is not None, "PREFLIGHT_FEATURE env manquant"

pre = next(s for s in agent["jobs"]["run"]["steps"] if s.get("id") == "preflight")
run = pre.get("run", "")
assert "PREFLIGHT_FEATURE" in run, "préflight doit lire PREFLIGHT_FEATURE"
assert "pf_feature" in run, "préflight doit résoudre pf_feature"
assert "max-global-preflight-gate.sh" in run, "porte fail-closed Max global absente"
assert 'IN_FEATURE' in run and 'PREFLIGHT_FEATURE' in run
# Ne pas affaiblir : buildGuard / ISA_STAMP_KEY restent
assert "ISA_STAMP_KEY" in str(pre.get("env", ""))

# fr-close-max : input + passage à _agent-run
close_on = on_block(close)
for block in ("workflow_dispatch", "workflow_call"):
    assert "preflight_feature" in close_on[block]["inputs"], \
        "fr-close-max %s sans preflight_feature" % block
with_ = close["jobs"]["run"]["with"]
assert with_.get("preflight_feature") == "${{ inputs.preflight_feature }}"
assert with_.get("feature") == "${{ inputs.feature }}"

# fr-max-parallel : plan émet preflight_feature ; max_global feature="" + preflight_feature
plan_out = maxp["jobs"]["plan"]["outputs"]
assert "preflight_feature" in plan_out, "plan sans output preflight_feature"
plan_run = maxp["jobs"]["plan"]["steps"]
build = next(s for s in plan_run if s.get("id") == "build")
assert "preflight_feature" in build["run"]
assert "tr ',' '+'" in build["run"] or 'tr \',\'' in build["run"]

mg = maxp["jobs"]["max_global"]["with"]
assert mg.get("feature") == "", "Max global doit garder feature vide (prompt ISA entière)"
assert "preflight_feature" in mg, "max_global doit passer preflight_feature"
assert "plan.outputs.preflight_feature" in str(mg["preflight_feature"])

print("OK   Max global : feature=\"\" + preflight_feature union (sans affaiblir buildGuard)")
PY

ok "workflows Max global / préflight branchés"
echo "PASS max-global-preflight-feature-test"
