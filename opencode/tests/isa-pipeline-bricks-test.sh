#!/usr/bin/env bash
# Vérifie le branchement P3 dans isa-pipeline.yml (uses: briques, max_parallel=2, pas de model).
#   opencode/tests/isa-pipeline-bricks-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
wf="$here/.github/workflows/isa-pipeline.yml"
[ -f "$wf" ] || { echo "FAIL fichier absent : $wf" >&2; exit 1; }

python3 - "$wf" <<'PY'
import sys
import yaml

path = sys.argv[1]
y = yaml.safe_load(open(path))
jobs = y["jobs"]

# Jobs briques attendus (ids)
required = [
    "route",
    "isa-vera",
    "isa-serena",
    "isa-build",
    "isa-verify",
    "isa-max",
    "isa-human-tick",
    "isa-close-prep",
    "collect-status",
    "advance",
]
for j in required:
    assert j in jobs, "job manquant : %s" % j

uses = {
    "isa-vera": "./.github/workflows/fr-plan-vera.yml",
    "isa-serena": "./.github/workflows/fr-plan-serena.yml",
    "isa-build": "./.github/workflows/fr-build-parallel.yml",
    "isa-verify": "./.github/workflows/fr-verify-parallel.yml",
    "isa-max": "./.github/workflows/fr-max-parallel.yml",
}
for jid, expected in uses.items():
    got = jobs[jid].get("uses")
    assert got == expected, "%s uses=%r attendu %r" % (jid, got, expected)
    # Jamais de model imposé
    with_ = jobs[jid].get("with") or {}
    assert "model" not in with_, "%s ne doit pas passer model" % jid
    # chain false pour vera/serena (pipeline possède le chaînage)
    if jid in ("isa-vera", "isa-serena"):
        assert with_.get("chain") is False, "%s chain doit être false" % jid

# verify : retry_blocked + max_parallel depuis route
vw = jobs["isa-verify"]["with"]
assert vw.get("retry_blocked") is True, "isa-verify retry_blocked"
assert "max_parallel" in vw, "isa-verify max_parallel"

# max : run_global conditionnel (uniquement next_step=max-global) + retry_blocked
mw = jobs["isa-max"]["with"]
rg = mw.get("run_global")
assert rg is not None, "isa-max run_global manquant"
# Expression GitHub Actions (pas true literal) : pause-human avant max-global si human ouvert
assert "max-global" in str(rg), "isa-max run_global doit dépendre de next_step==max-global (got %r)" % (rg,)
assert mw.get("retry_blocked") is True, "isa-max retry_blocked"
# Garde-fou brick-fullrun sur ISA produit
text_early = open(path).read()
assert "brick-fullrun.md interdit" in text_early or "interdit avec isa_path produit" in text_early

# close-prep / human-tick = jobs locaux (pas uses fr-close-max)
assert "uses" not in jobs["isa-close-prep"], "close-prep ne doit pas appeler fr-close-max"
assert "uses" not in jobs["isa-human-tick"], "human-tick pause = job local (wake opt-in)"

# Bug B : collect-status rafraîchit le dash (pas seulement pause-human)
cs_steps = jobs["collect-status"]["steps"]
cs_text = "\n".join(str(s) for s in cs_steps)
assert "isa-pipeline-dash-refresh.sh" in cs_text, "collect-status doit rafraîchir le dash"

# Propagation features + gate auto max/close-prep (chaînage limité)
assert "may-auto-escalate" in cs_text, "collect-status doit appeler may-auto-escalate"
assert "pause-human" in cs_text and "features limitées" in cs_text, \
    "collect-status doit basculer pause-human si features limitées"
assert "IN_FEATURES" in cs_text, "collect-status doit lire IN_FEATURES"
adv_steps = jobs["advance"]["steps"]
adv_text = "\n".join(str(s) for s in adv_steps)
assert "--features" in adv_text and "IN_FEATURES" in adv_text, \
    "advance doit propager --features au dispatch"
route_out = jobs["route"].get("outputs") or {}
assert "features" in route_out, "route doit exposer outputs.features"
assert "normalize-features" in open(path).read(), "route doit valider via normalize-features"

# Défauts Papa
on = y.get("on", y.get(True))
for block in ("workflow_dispatch", "workflow_call"):
    inputs = on[block]["inputs"]
    assert str(inputs["max_parallel"].get("default")) == "2"
    assert str(inputs["timeout_minutes"].get("default")) == "28"
    assert str(inputs["next_step"].get("default")) == "vera"

# Texte : pas de -f model / mention wake opt-in / stops P4
text = open(path).read()
assert "jamais -f model" in text or "jamais -f model" in text.lower() or "Jamais main/master, jamais -f model" in text
assert "wake_pipeline" in text
assert "0 LLM" in text or "0 LLM" in text
assert "stop-timeout" in text, "route doit accepter stop-timeout (P4)"
assert "stop-oom" in text, "route doit accepter stop-oom (P4)"

print("PASS isa-pipeline-bricks-test")
PY
