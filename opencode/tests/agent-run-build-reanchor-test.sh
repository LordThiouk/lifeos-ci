#!/usr/bin/env bash
# Build nominal : le préambule _agent-run (CHAIN_PHASE=build) et ci-preamble
# imposent un re-ancrage ISATool tick --evidence après tests rejoués.
#   opencode/tests/agent-run-build-reanchor-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

wf="$here/../.github/workflows/_agent-run.yml"
preamble="$here/ci-preamble.md"
[ -f "$wf" ] || ko "workflow introuvable : $wf"
[ -f "$preamble" ] || ko "préambule introuvable : $preamble"

python3 - "$wf" "$preamble" <<'PY' || exit 1
import sys

wf, preamble = open(sys.argv[1], encoding="utf-8").read(), open(sys.argv[2], encoding="utf-8").read()

# Gardes non affaiblies (le fichier entier, pas seulement le nouveau bloc).
for needle in ("buildGuard", "proveStart", "buildSignGuardError"):
    assert needle in wf, "garde absente de _agent-run.yml : %s" % needle

# Le bloc n'est injecté que pour chain_phase=build.
idx = wf.find('if [ "${CHAIN_PHASE:-}" = build ]; then')
assert idx > 0, "condition CHAIN_PHASE=build manquante autour du re-ancrage"
block = wf[idx : idx + 1800]
for needle in (
    "ISATool.ts tick --evidence",
    "rejoue",
    "Interdit : cocher sans rejouer",
    "affaiblis pas buildGuard",
    "re-ancrer une preuve périmée",
    "hors du périmètre du PROMPT",
    "prime sur l",
    "interdiction d",
):
    assert needle in block, "préambule build incomplet : %r" % needle

# Hors build : le tick --evidence du workflow reste le message d'erreur sign_carry
# (pas une instruction agent générique).
assert "garde du build : preuves périmées avant signature" in wf

# ci-preamble (fullrun / duplication) : même contrat, pas de re-coche à l'aveugle.
# La section doit venir APRÈS « Tu ne pousses rien » (R1 : ne pas couper les règles générales).
for needle in (
    "ISATool.ts tick --evidence",
    "re-coche à l'aveugle",
    "N'affaiblis pas buildGuard / proveStart / buildSignGuardError",
    "Ignore cette section si tu n'es pas en build",
    "re-ancrer une preuve périmée",
    "hors du périmètre du PROMPT",
    "prime sur l'interdiction d'élargir",
):
    assert needle in preamble, "ci-preamble incomplet : %r" % needle
i_push = preamble.index("Tu ne pousses rien")
i_preuves = preamble.index("## Preuves build")
assert i_push < i_preuves, "Preuves build doit suivre les règles générales, pas les couper"

print("OK   re-ancrage build nominal (tick --evidence après tests, gardes intactes)")
PY

echo "PASS agent-run-build-reanchor : prompt build impose tick --evidence après tests rejoués"
