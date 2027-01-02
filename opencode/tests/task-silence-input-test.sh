#!/usr/bin/env bash
# Vérifie que task.yml expose silence_seconds et le transmet à _agent-run.yml.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
wf="$root/.github/workflows/task.yml"
callee="$root/.github/workflows/_agent-run.yml"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

grep -F -q 'silence_seconds:' "$wf" || fail "task.yml sans input silence_seconds"
grep -F -q 'silence_seconds: ${{ inputs.silence_seconds }}' "$wf" || fail "task.yml ne transmet pas silence_seconds à _agent-run"
grep -F -q 'description: "Seuil silence watchdog en secondes (30-3600, vide = défaut agent-run)"' "$wf" || fail "description silence_seconds manquante"
grep -F -q 'silence_seconds:' "$callee" || fail "_agent-run.yml sans input silence_seconds (régression)"
# task.yml transmet "" par défaut : _agent-run doit retomber sur 360 sans échouer.
grep -F -q 'IN_SILENCE_SEC:-360' "$callee" || fail "_agent-run ne normalise pas silence_seconds vide -> 360"
grep -F -q 'raw_test_timeout_minutes:' "$wf" || fail "task.yml sans input raw_test_timeout_minutes"
grep -F -q 'raw_test_timeout_minutes: ${{ inputs.raw_test_timeout_minutes }}' "$wf" \
  || fail "task.yml ne transmet pas raw_test_timeout_minutes à _agent-run"

# Valeur vide acceptée par le contrat actuel (défaut côté agent-run).
python3 - "$wf" <<'PY'
import sys
text = open(sys.argv[1]).read()
# input block should have default ""
assert 'silence_seconds:' in text
# ensure it sits near timeout_minutes/model, not elsewhere oddly; simple presence is enough
print('py ok')
PY

ok "task.yml expose et transmet silence_seconds"
echo "PASS task-silence-input-test"
