#!/usr/bin/env bash
# Tests statiques du branchement « verify par feature » dans les workflows :
# feature/read_only, contrôles mécaniques avant opencode, cache verify/*, quota
# rouge et propagation _next. Aucun réseau.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
wf="$here/../.github/workflows"
run="$wf/_agent-run.yml"
next="$wf/_next.yml"
for f in "$run" "$next" "$wf/fr-verify-forge-audit.yml" "$wf/fr-verify-silas.yml" "$wf/fr-verify-code-review.yml"; do
  [ -f "$f" ] || { echo "FAIL fichier absent : $f" >&2; exit 1; }
done

python3 - "$run" "$next" "$wf" <<'PY'
import sys, yaml

run_path, next_path, wf = sys.argv[1:4]
y = yaml.safe_load(open(run_path))
inputs = y[True]["workflow_call"]["inputs"]
assert "feature" in inputs, "_agent-run ne déclare pas feature"
assert "read_only_target" in inputs, "_agent-run ne déclare pas read_only_target"
assert inputs["read_only_target"]["type"] == "boolean"
steps = y["jobs"]["run"]["steps"]
names = [s.get("name", "") for s in steps]

def idx(needle):
    for i, n in enumerate(names):
        if needle in n:
            return i
    raise AssertionError("step introuvable : %s" % needle)

i_pre = idx("Préflight du lien")
i_mech = idx("Contrôles mécaniques")
i_ffmpeg = idx("Installer ffmpeg")
i_live = idx("Journal en direct")
i_oc = idx("Exécuter opencode")
i_cache = idx("Charger le cache des verdicts")
i_prompt = idx("Préparer le prompt")
i_gate = idx("Porte statut verify")
i_raw = idx("Tests bruts (verify, mécanique)")
i_rawgate = idx("Porte sortie brute des tests (verify)")
i_persist = idx("Enregistrer le verdict")
i_push = idx("Porte gitleaks")
i_final = idx("Statut final")
assert i_pre < i_mech < i_ffmpeg < i_live < i_oc, "mécanique doit être après préflight et avant ffmpeg/livelog/opencode"
assert i_cache < i_prompt < i_oc, "cache doit être chargé avant le prompt et opencode"
assert i_oc < i_gate < i_persist < i_push, "porte quota doit suivre opencode et précéder le cache/push"
assert "read_only_target" in str(steps[i_gate].get("if", "")), "porte quota réservée aux verify"
assert i_oc < i_raw < i_rawgate < i_persist, "tests bruts et porte doivent suivre opencode et précéder le verdict"
for label, st in (("Tests bruts", steps[i_raw]), ("Porte sortie brute", steps[i_rawgate])):
    cond = str(st.get("if", ""))
    assert "always()" in cond and "read_only_target" in cond \
        and "CHAIN_PHASE" in cond and "verify" in cond, \
        "%s non conditionné au verify" % label
raw = steps[i_raw].get("run", "")
for needle in ("verify-raw-tests.sh", "extract-cmds", "run", "--prompt", "--dir target",
               "--out", "redact-log.sh", "Sortie opencode (masquée)"):
    assert needle in raw, "tests bruts incomplets : %r" % needle
rawgate = steps[i_rawgate].get("run", "")
for needle in ("verify-raw-tests.sh", "gate", "--log", "GITHUB_STEP_SUMMARY",
               "raw-gate.txt", "exit 1"):
    assert needle in rawgate, "porte sortie brute incomplète : %r" % needle

gate = steps[i_gate].get("run", "")
for needle in ("verify-status-gate.sh", "--status", "require-verdict", "OC_STATUS", "task-done"):
    assert needle in gate, "porte quota incomplète : %r" % needle
final = steps[i_final].get("run", "")
assert "READ_ONLY_TARGET" in final and "quota = rouge" in final, "quota doit être rouge pour un verify"
assert i_persist < i_push, "verdict doit être enregistré avant le push"

val = steps[idx("Validation des entrées")].get("run", "")
assert "feature invalide" in val and "read_only_target exige isa_path" in val
assert "read_only_target est incompatible avec lifeos_write=true" in val

prompt = steps[i_prompt].get("run", "")
assert "isa-features.sh" in prompt and "## Feature à vérifier" in prompt
assert "Preuves citées" in prompt and "Consigne verify" in prompt
assert "ne modifie pas la cible" in prompt

mech = steps[i_mech].get("run", "")
for needle in ("verify-mech-checks.sh", "--feature", "--json", "origin/main"):
    assert needle in mech, "mécanique incomplet : %r" % needle
inject = steps[idx("Injecter les contrôles mécaniques")].get("run", "")
assert "mech.md" in inject and "prompt.md" in inject

oc = steps[i_oc]
assert "verdictcache.outputs.cached" in str(oc.get("if", "")), "opencode doit être sauté si PASS en cache"

cache = steps[i_cache].get("run", "")
for needle in ("verify/$slug", "verify-verdict.sh", "get", "cached-task-done.md",
               "verify-raw-tests.sh", "empty-hash"):
    assert needle in cache, "cache incomplet : %r" % needle

persist = steps[i_persist].get("run", "")
for needle in ("from-task-done", "verify-verdict.sh", "put", "files-hash",
               "verify-raw-tests.sh", "empty-hash", "raw-gate.txt", "verdict=BLOCK", "::error::"):
    assert needle in persist, "persistance incomplète : %r" % needle

push = steps[i_push].get("run", "")
assert "READ_ONLY_TARGET" in push, "push ne respecte pas read_only_target"
assert 'HEAD:refs/heads/$state_branch' in push, "état verify non poussé sur sa branche"
assert push.index("READ_ONLY_TARGET") < push.index('push_branch "$r" "$dir" "$base" "$IN_BRANCH"')
assert 'verify/$slug' in push or 'verify/' in push

for name in ("Journal en direct", "Push périodique des wip"):
    st = steps[idx(name)]
    assert "read_only_target" in str(st.get("if", "")), "%s doit être désactivé en lecture seule" % name

n = yaml.safe_load(open(next_path))
ni = n[True]["workflow_call"]["inputs"]
assert "feature" in ni and "read_only_target" in ni
nrun = n["jobs"]["next"]["steps"][0]["run"]
for needle in ("IN_FEATURE", "READ_ONLY_TARGET", "declares_feature", "declares_readonly",
               '-f feature="$IN_FEATURE"', '-F read_only_target="$READ_ONLY_TARGET"'):
    assert needle in nrun, "_next ne propage pas %r" % needle

for name in ("fr-verify-forge-audit.yml", "fr-verify-silas.yml", "fr-verify-code-review.yml"):
    p = wf + "/" + name
    w = yaml.safe_load(open(p))
    on = w[True]
    for section in ("workflow_dispatch", "workflow_call"):
        ins = on[section]["inputs"]
        assert "feature" in ins, "%s/%s sans feature" % (name, section)
        assert ins["timeout_minutes"]["default"] == "15", "%s/%s timeout != 15" % (name, section)
        assert ins["model"]["default"] == "opencode/deepseek-v4.1-flash-free", "%s/%s modèle != deepseek" % (name, section)
    with_run = w["jobs"]["run"]["with"]
    assert with_run["read_only_target"] is True
    assert with_run["feature"] == "${{ inputs.feature }}"
    with_next = w["jobs"]["next"]["with"]
    assert with_next["feature"] == "${{ inputs.feature }}"
    assert with_next["read_only_target"] is True

print("OK   verify par feature branché : feature, mécanique, cache verify/*, quota et _next")
PY

echo "PASS verify-workflow-test : workflows verify par feature"
