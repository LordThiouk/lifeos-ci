#!/usr/bin/env bash
# Vérifie le timeout HTTP court opencode (120 s) dans la config générée par
# _agent-run.yml et le watchdog silence-watch.sh (défaut 360 s, sans pkill global).
#   opencode/tests/http-timeout-silence-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

src="$here/config/opencode.json"
wf="$here/../.github/workflows/_agent-run.yml"
sw="$here/silence-watch.sh"
[ -f "$src" ] || ko "config opencode introuvable : $src"
[ -f "$wf" ] || ko "workflow introuvable : $wf"
[ -f "$sw" ] || ko "silence-watch.sh introuvable : $sw"

python3 - "$src" "$wf" "$sw" <<'PY'
import json
import re
import sys
import textwrap

src_path, wf_path, sw_path = sys.argv[1:4]

cfg = json.load(open(src_path))
timeout = cfg["provider"]["opencode"]["options"]["timeout"]
assert timeout == 120000, "opencode.json: timeout HTTP != 120000 (%r)" % (timeout,)
print("OK   opencode.json: provider.opencode.options.timeout = 120000")

raw = open(wf_path).read()
m = re.search(
    r"cat > \"\$RUNNER_TEMP/oc/opencode\.json\" <<'CFG'\n(.*?)\n\s*CFG\s*\n",
    raw,
    re.S,
)
assert m, "_agent-run.yml: bloc CFG opencode.json introuvable"
generated = json.loads(textwrap.dedent(m.group(1)))
gsrc = generated.get("provider", {}).get("opencode", {}).get("options", {}).get("timeout")
assert gsrc == 120000, "_agent-run.yml: timeout HTTP généré != 120000 (%r)" % (gsrc,)
assert "merge-agents.sh" in raw, "_agent-run.yml: fusion .agent absente"
# Le timeout HTTP généré ne dépend pas que du heredoc : il est re-fusionné
# depuis la config de référence figée (provider.opencode.options.timeout).
assert ".provider.opencode.options.timeout = $tmo" in raw, \
    "_agent-run.yml: re-fusion jq du timeout HTTP depuis la référence absente"
assert '"$TOOLS_DIR/opencode/config/opencode.json"' in raw, \
    "_agent-run.yml: lecture de la config de référence absente"
print("OK   _agent-run.yml: config générée valide, timeout HTTP = 120000")

sw = open(sw_path).read()
assert re.search(r"(?m)^sec=360\s*$", sw), "silence-watch.sh: défaut sec != 360"
assert not re.search(r"pkill\s+-KILL\s+-f\s+['\"]?\(\^\|\[\s/\]\)opencode run", sw), \
    "silence-watch.sh: pkill -KILL -f 'opencode run' global encore présent"
print("OK   silence-watch.sh: défaut 360 s, sans pkill global opencode run")
PY

echo "PASS http-timeout-silence"
