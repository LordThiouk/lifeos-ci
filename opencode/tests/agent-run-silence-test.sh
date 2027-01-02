#!/usr/bin/env bash
# Vérifie le garde-fou silence → bascule dans _agent-run.yml (mini FullRun).
#   opencode/tests/agent-run-silence-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

wf="$here/../.github/workflows/_agent-run.yml"
[ -f "$wf" ] || ko "workflow introuvable : $wf"
[ -x "$here/silence-watch.sh" ] || ko "silence-watch.sh manquant"

python3 - "$wf" <<'PY' || exit 1
import sys
import yaml

y = yaml.safe_load(open(sys.argv[1]))
steps = y["jobs"]["run"]["steps"]
oc = next(s for s in steps if "Exécuter opencode" in s.get("name", ""))
run = oc.get("run", "")

for needle in (
    'silence-watch.sh',
    'OC_SILENCE_SEC:-360',
    'silence.flag',
    'Silence ${SILENCE_SEC}s sans sortie',
    'bascule vers le modèle suivant',
    'oc-wrap.sh',
    'OPENCODE_HTTPS_PROXY',
    'proxy_env',
    'Quota atteint sur $m : bascule vers le modèle suivant',
):
    assert needle in run, "garde-fou silence/proxy/chaîne incomplet : %r absent" % needle
assert 'bash -c' not in run or 'oc-wrap.sh' in run

# Plus de limite à une seule bascule quota/erreur.
assert "bascule unique vers le modèle suivant" not in run, \
    "bascule encore limitée à un seul modèle suivant"

# La bascule silence doit précéder le traitement quota (sinon on brûle le plafond).
i_silence = run.index("silence.flag")
i_quota = run.index('quota.sh" next')
assert i_silence < i_quota, "contrôle silence doit précéder quota.sh next"

print("OK   silence-watch + proxy + chaîne models branchés dans Exécuter opencode")
PY

# models.txt : catalogue free réduit aux 5 meilleurs modèles code (décision Papa 2027-01-01)
models="$here/../models.txt"
[ -f "$models" ] || ko "models.txt manquant"
python3 - "$models" <<'PY' || exit 1
import sys
lines = []
for raw in open(sys.argv[1]):
    s = raw.strip()
    if not s or s.startswith("#"):
        continue
    lines.append(s)
need = {
    "opencode/deepseek-v4.1-flash-free",
    "opencode/mimo-v2.6-flash-free",
    "opencode/muse-ember-1.1-free",
    "opencode/hy4-flash-free",
    "opencode/iceman-free",
}
forbidden = {
    "opencode/beam-free",
    "opencode/flint-40b-free",
    "opencode/tidepool-alpha-free",
    "opencode/subq-savant-1.4-free",
    "opencode/seaglass-alpha-free",
    "opencode/nemotron-3.5-super-vl-free",
    "opencode/nemotron-3.5-lightning-free",
    "opencode/big-pickle",
    "opencode/flint-v1.1-free",
}
missing = sorted(need - set(lines))
assert not missing, "models.txt incomplet : %s" % missing
assert lines[0] == "opencode/deepseek-v4.1-flash-free", "défaut models.txt != deepseek"
extra_gone = sorted(set(lines) & forbidden)
assert not extra_gone, "models.txt contient des modèles retirés : %s" % extra_gone
assert len(lines) >= 5, "models.txt trop court (%d)" % len(lines)
print("OK   models.txt catalogue free (%d modèles)" % len(lines))
PY

# run-fullrun.sh doit admettre big-pickle dans OC_MODEL_CHAIN (comme quota.sh / workflow).
run_full="$here/run-fullrun.sh"
[ -f "$run_full" ] || ko "run-fullrun.sh manquant"
python3 - "$run_full" <<'PY' || exit 1
import sys
src = open(sys.argv[1]).read()
assert 'opencode/big-pickle' in src, "run-fullrun.sh ne mentionne pas big-pickle"
# Validation de chaîne : exception explicite (pas seulement un commentaire).
needle = '== "opencode/big-pickle"'
assert needle in src, "run-fullrun.sh: validation chaîne sans exception big-pickle"
# Et pas de validation *-free seule juste après le filtre principal sans l'exception.
print("OK   run-fullrun.sh admet big-pickle dans la chaîne de secours")
PY

echo "PASS agent-run-silence : garde-fou silence + catalogue free + proxy"
