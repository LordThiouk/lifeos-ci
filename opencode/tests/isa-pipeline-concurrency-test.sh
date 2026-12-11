#!/usr/bin/env bash
# Verrou concurrence isa-pipeline.yml : (target_repo, branch, isa_path).
#   opencode/tests/isa-pipeline-concurrency-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
wf="$here/.github/workflows/isa-pipeline.yml"
[ -f "$wf" ] || { echo "FAIL fichier absent : $wf" >&2; exit 1; }

python3 - "$wf" <<'PY'
import sys
import yaml

path = sys.argv[1]
y = yaml.safe_load(open(path))
c = y.get("concurrency") or {}
group = c.get("group")
assert isinstance(group, str), "concurrency.group absent"
assert "cancel-in-progress" in c and c["cancel-in-progress"] is False, "cancel-in-progress doit être false"
for needle in (
    "inputs.target_repo",
    "inputs.branch",
    "inputs.isa_path",
):
    assert needle in group, "groupe doit inclure %s (vu %r)" % (needle, group)
assert group.startswith("isa-pipe-") or "isa-pipe-" in group, "préfixe isa-pipe- attendu : %r" % group
# Défaut max_parallel = 2 (Papa)
# PyYAML 1.1 : la clé `on` devient True.
on = y.get("on", y.get(True))
for block in ("workflow_dispatch", "workflow_call"):
    inputs = on[block]["inputs"]
    mp = inputs["max_parallel"]
    assert str(mp.get("default")) == "2", "%s max_parallel default=%r" % (block, mp.get("default"))
    assert str(inputs["timeout_minutes"].get("default")) == "28"
print("PASS isa-pipeline-concurrency-test")
PY
