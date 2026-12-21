#!/usr/bin/env bash
# Vérifie l'activation de Flutter 3.44.9 dans _agent-run.yml pour tous les jobs
# (task, build, verify, max) sur un dépôt Flutter, sans imposer read_only_target.
#   opencode/tests/agent-run-flutter-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

wf="$here/../.github/workflows/_agent-run.yml"
[ -f "$wf" ] || ko "workflow introuvable : $wf"

python3 - "$wf" <<'PY' || exit 1
import sys
import yaml

y = yaml.safe_load(open(sys.argv[1]))
steps = y["jobs"]["run"]["steps"]

detect = next((s for s in steps if s.get("id") == "detect"), None)
assert detect is not None, "step de détection (id: detect) introuvable"
dcond = str(detect.get("if", ""))
assert "read_only_target" not in dcond, \
    "la détection Flutter ne doit pas être restreinte par read_only_target : %r" % dcond

install = next((s for s in steps if s.get("uses") == "subosito/flutter-action@v2"), None)
assert install is not None, "step subosito/flutter-action@v2 introuvable"
with_ = install.get("with") or {}
assert str(with_.get("flutter-version")) == "3.44.9", \
    "flutter-version doit valoir 3.44.9, obtenu %r" % with_.get("flutter-version")
assert str(with_.get("channel")) == "stable", \
    "channel doit valoir stable, obtenu %r" % with_.get("channel")
assert with_.get("cache") is True, "cache Flutter doit être activé"
cond = str(install.get("if", ""))
assert "steps.detect.outputs.flutter == 'true'" in cond, \
    "condition Flutter sans garde steps.detect.outputs.flutter : %r" % cond
assert "read_only_target" not in cond, \
    "l'installation Flutter ne doit pas être restreinte par read_only_target : %r" % cond

print("OK   Flutter 3.44.9 installé pour tout dépôt Flutter (task/build/verify/max)")
PY

echo "PASS agent-run-flutter : Flutter 3.44.9 activé sans restriction read_only_target"
