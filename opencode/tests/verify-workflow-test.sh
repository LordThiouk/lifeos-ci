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
# fr-sign-verify.yml : le --repo de la signature de verdict doit être absolu.
fs="$wf/fr-sign-verify.yml"
grep -q -- '--repo "$GITHUB_WORKSPACE/target"' "$fs" \
  || { echo "FAIL fr-sign-verify.yml : --repo absolu absent" >&2; exit 1; }
if grep -q -- '--repo target' "$fs"; then
  echo "FAIL fr-sign-verify.yml : --repo relatif encore présent" >&2
  exit 1
fi

python3 - "$run" "$next" "$wf" <<'PY'
import os, sys, yaml

run_path, next_path, wf = sys.argv[1:4]
y = yaml.safe_load(open(run_path))
inputs = y[True]["workflow_call"]["inputs"]
assert "feature" in inputs, "_agent-run ne déclare pas feature"
assert "read_only_target" in inputs, "_agent-run ne déclare pas read_only_target"
assert inputs["read_only_target"]["type"] == "boolean"
assert "raw_test_timeout_minutes" in inputs
assert "verify_raw_timeout_minutes" in inputs

run_job = y["jobs"]["run"]
steps = run_job["steps"]
names = [s.get("name", "") for s in steps]

def idx(needle):
    for i, n in enumerate(names):
        if needle in n:
            return i
    raise AssertionError("step introuvable : %s" % needle)

i_pre = idx("Préflight du lien")
i_mech = idx("Contrôles mécaniques")
i_merged = idx("Commits cités appartenant à une PR fusionnée")
i_ffmpeg = idx("Installer ffmpeg")
i_live = idx("Journal en direct")
i_oc = idx("Exécuter opencode")
i_cache = idx("Charger le cache des verdicts")
i_prompt = idx("Préparer le prompt")
i_gate = idx("Porte statut verify")
i_push = idx("Porte gitleaks")
assert i_pre < i_mech < i_ffmpeg < i_live < i_oc, "mécanique doit être après préflight et avant ffmpeg/livelog/opencode"
assert i_cache < i_prompt < i_oc, "cache doit être chargé avant le prompt et opencode"
assert i_oc < i_gate < i_push, "porte quota doit suivre opencode et précéder le push"
assert "read_only_target" in str(steps[i_gate].get("if", "")), "porte quota réservée aux verify"

# Tests bruts : job séparé (propre timeout), pas dans le job opencode.
assert "raw-tests" in y["jobs"], "job raw-tests manquant"
assert "finalize" in y["jobs"], "job finalize manquant"
raw_job = y["jobs"]["raw-tests"]
fin_job = y["jobs"]["finalize"]
assert raw_job["needs"] == "run"
assert "raw_tests_applies" in str(raw_job.get("if", ""))
assert str(raw_job["timeout-minutes"]).count("raw_test_job_timeout") == 1
assert fin_job["needs"] == ["run", "raw-tests"]
assert "always()" in str(fin_job.get("if", ""))
# outputs nécessaires au job séparé (pas de GITHUB_ENV partagé)
run_out = run_job.get("outputs", {})
for k in ("raw_tests_applies", "raw_test_job_timeout", "target_sha", "cmds_hash",
          "target_private", "uv_used", "oc_status", "model", "verdict", "head_sha", "state_branch",
          "reviewer_counts"):
    assert k in run_out, "output run manquant: %s" % k

raw_steps = raw_job["steps"]
raw_names = [s.get("name", "") for s in raw_steps]
def ridx(needle):
    for i, n in enumerate(raw_names):
        if needle in n:
            return i
    raise AssertionError("raw-tests step introuvable : %s" % needle)

i_raw = ridx("Tests bruts (verify, mécanique)")
i_rawgate = ridx("Porte sortie brute des tests (verify)")
assert i_raw < i_rawgate
raw = raw_steps[i_raw].get("run", "")
for needle in ("verify-raw-tests.sh", "run", "--cmds-file", "verify-test-cmds.txt",
               "--dir target", "--out", "--timeout-min", "IN_RAW_TEST_TIMEOUT_MIN"):
    assert needle in raw, "tests bruts incomplets : %r" % needle
assert "--prompt" not in raw, "tests bruts ne doivent plus lire le prompt"
for banned in ("redact-log.sh", "opencode.log", "Sortie opencode", "extract-cmds"):
    assert banned not in raw, "tests bruts ne doivent plus lire opencode : %r" % banned
rawgate = raw_steps[i_rawgate].get("run", "")
for needle in ("verify-raw-tests.sh", "gate", "--log", "GITHUB_STEP_SUMMARY",
               "raw-gate.txt", "exit 1", "--reference-counts", "RAW_TESTS_REVIEWER_COUNTS"):
    assert needle in rawgate, "porte sortie brute incomplète : %r" % needle
# Scellé régénéré au SHA figé + hash vérifié (pas d'artefact public)
seal = raw_steps[ridx("Sceller le fichier de commandes")].get("run", "")
for needle in ("RAW_TESTS_CMDS_HASH", "sha256sum", "test-cmds", "human-only", "0444"):
    assert needle in seal, "scellé job raw-tests incomplet : %r" % needle

gate = steps[i_gate].get("run", "")
for needle in ("verify-status-gate.sh", "--status", "require-verdict", "OC_STATUS", "task-done"):
    assert needle in gate, "porte quota incomplète : %r" % needle

# Verdict final dans finalize : combine relecteur + tests bruts, push état, notif fin.
fin_steps = fin_job["steps"]
fin_names = [s.get("name", "") for s in fin_steps]
def fidx(needle):
    for i, n in enumerate(fin_names):
        if needle in n:
            return i
    raise AssertionError("finalize step introuvable : %s" % needle)
i_persist = fidx("Verdict final")
i_vpush = fidx("Pousser l'état verify")
i_final = fidx("Statut final")
i_notify = fidx("Notification de fin")
assert i_persist < i_vpush < i_final < i_notify
persist = fin_steps[i_persist].get("run", "")
for needle in ("verify-verdict.sh", "put", "files-hash", "empty-hash",
               "FINAL_RAW_APPLIES", "FINAL_RAW_RESULT", "FINAL_RAW_COMPLETED",
               "tests bruts non terminés (limite)", "raw_tests_role", "code-review", "Forge", "Silas",
               "raw_not_finished", "old_verdict", "verdict déclaré fail", "get",
               "ne jamais effacer"):
    assert needle in persist, "persistance finale incomplète : %r" % needle
assert "put-failure" in persist and "verdict existant conservé" in persist
assert 'oc_verdict" != fail' in persist
vpush = fin_steps[i_vpush].get("run", "")
assert "READ_ONLY_TARGET" in vpush
assert 'HEAD:refs/heads/$state_branch' in vpush
final = fin_steps[i_final].get("run", "")
assert "READ_ONLY_TARGET" in final and "quota = rouge" in final
assert "tests bruts non terminés (limite)" in final and "verdict_fail" in final
# Une seule notification de fin (job finalize), pas dans run.
assert not any("Notification de fin" in n for n in names), "notification de fin ne doit pas être dans run"

val = steps[idx("Validation des entrées")].get("run", "")
assert "feature invalide" in val and "read_only_target exige isa_path" in val
assert "read_only_target est incompatible avec lifeos_write=true" in val
assert "raw_test_job_timeout" in val and "raw_tests_applies" in val

prompt = steps[i_prompt].get("run", "")
assert "isa-features.sh" in prompt and "## Feature à vérifier" in prompt
assert "Preuves citées" in prompt and "Consigne verify" in prompt
assert "ne modifie pas la cible" in prompt
assert "test-cmds" in prompt and "verify-test-cmds.txt" in prompt
assert "STATE_DIR/bases" in prompt and "git -C target show" in prompt
assert "0444" in prompt

for key, default in (("raw_test_timeout_minutes", "45"),
                     ("verify_raw_timeout_minutes", ""),
                     ("silence_seconds", "360"),
                     ("timeout_margin_minutes", "5")):
    assert str(inputs[key]["default"]) == default, "défaut %s != %s" % (key, default)
for needle in ("IN_SILENCE_SEC:-360", "IN_RAW_TEST_TIMEOUT_MIN:-45"):
    assert needle in val, "validation sans repli par défaut : %r" % needle
assert '>> "$GITHUB_ENV"' not in val
oc_env = steps[i_oc].get("env", {}) or {}
assert "OC_SILENCE_SEC" in oc_env
oc_run = steps[i_oc].get("run", "")
assert "IN_TIMEOUT_MARGIN_MIN" in oc_run
mech = steps[i_mech].get("run", "")
for needle in ("verify-mech-checks.sh", "--feature", "--json", "origin/main",
               "--raw-test-timeout-min", "IN_RAW_TEST_TIMEOUT_MIN"):
    assert needle in mech, "mécanique incomplet : %r" % needle
assert "IN_VERIFY_RAW_TIMEOUT_MIN:-${IN_RAW_TEST_TIMEOUT_MIN:-45}" in mech
inject = steps[idx("Injecter les contrôles mécaniques")].get("run", "")
assert i_merged < i_mech and "--merged-commits" in mech
assert "GH_TOKEN" in steps[i_merged]["env"]
assert "TOKEN" not in str(steps[i_mech].get("env", {}))
assert "mech.md" in inject and "prompt.md" in inject

i_detect_uv = idx("Détecter uv")
i_install_uv = idx("Installer uv")
assert i_detect_uv < i_install_uv < i_oc
detect_uv = steps[i_detect_uv].get("run", "")
for needle in ("uv.lock", "pyproject.toml", "verify-test-cmds.txt", "used="):
    assert needle in detect_uv
assert str(steps[i_install_uv].get("if", "")) == "steps.detect_uv.outputs.used == 'true'"
install_uv = steps[i_install_uv].get("run", "")
assert "test-env.sh" in install_uv and "uv-install" in install_uv
test_env = open(os.path.join(os.path.dirname(run_path), "../../opencode/test-env.sh"), encoding="utf-8").read()
for needle in ("UV_VERSION", "UV_SHA256", "sha256sum -c",
               "astral-sh/uv/releases/download", "/usr/local/bin/uv"):
    assert needle in test_env
for key in ("UV_VERSION", "UV_SHA256"):
    assert key in y["env"]

oc = steps[i_oc]
assert "verdictcache.outputs.cached" in str(oc.get("if", ""))

cache = steps[i_cache].get("run", "")
for needle in ("verify/$slug", "verify-verdict.sh", "get", "cached-task-done.md",
               "verify-raw-tests.sh", "empty-hash"):
    assert needle in cache

push = steps[i_push].get("run", "")
assert "READ_ONLY_TARGET" in push
# état verify poussé dans le job finalize (après tests bruts), pas dans run
assert 'state_branch="verify/$slug' not in push
vpush = fin_steps[i_vpush].get("run", "")
assert 'verify/$slug' in vpush or 'verify/' in vpush

for name in ("Journal en direct", "Push périodique des wip"):
    st = steps[idx(name)]
    assert "read_only_target" in str(st.get("if", ""))

n = yaml.safe_load(open(next_path))
ni = n[True]["workflow_call"]["inputs"]
assert "feature" in ni and "read_only_target" in ni
nrun = n["jobs"]["next"]["steps"][0]["run"]
for needle in ("IN_FEATURE", "READ_ONLY_TARGET", "declares_feature", "declares_readonly",
               '-f feature="$IN_FEATURE"', '-F read_only_target="$READ_ONLY_TARGET"'):
    assert needle in nrun

for name in ("fr-verify-forge-audit.yml", "fr-verify-silas.yml", "fr-verify-code-review.yml"):
    p = wf + "/" + name
    w = yaml.safe_load(open(p))
    on = w[True]
    for section in ("workflow_dispatch", "workflow_call"):
        ins = on[section]["inputs"]
        assert "feature" in ins, "%s/%s sans feature" % (name, section)
        assert ins["timeout_minutes"]["default"] == "15", "%s/%s timeout != 15" % (name, section)
        assert str(ins["raw_test_timeout_minutes"]["default"]) == "45", \
            "%s/%s raw_test_timeout_minutes != 45" % (name, section)
        assert ins["model"]["default"] == "opencode/deepseek-v4.1-flash-free", "%s/%s modèle != deepseek" % (name, section)
    with_run = w["jobs"]["run"]["with"]
    assert with_run["read_only_target"] is True
    assert with_run["feature"] == "${{ inputs.feature }}"
    assert with_run["raw_test_timeout_minutes"] == "${{ inputs.raw_test_timeout_minutes }}", \
        "%s ne transmet pas raw_test_timeout_minutes à _agent-run" % name
    with_next = w["jobs"]["next"]["with"]
    assert with_next["feature"] == "${{ inputs.feature }}"
    assert with_next["read_only_target"] is True

# fr-verify-parallel : timeouts configurables transmis à _agent-run
vp = yaml.safe_load(open(wf + "/fr-verify-parallel.yml"))
von = vp[True]
for section in ("workflow_dispatch", "workflow_call"):
    ins = von[section]["inputs"]
    assert str(ins["raw_test_timeout_minutes"]["default"]) == "45"
    assert str(ins["verify_raw_timeout_minutes"]["default"]) == ""
    assert str(ins["silence_seconds"]["default"]) == "360"
    assert ins["uv_project"]["default"] == "" and ins["uv_project"]["required"] is False
    assert str(ins["timeout_margin_minutes"]["default"]) == "5"
vwith = vp["jobs"]["verify"]["with"]
assert vwith["raw_test_timeout_minutes"] == "${{ inputs.raw_test_timeout_minutes }}"
assert vwith["verify_raw_timeout_minutes"] == "${{ inputs.verify_raw_timeout_minutes }}"
# Projet Python déclaré : facultatif, transmis de bout en bout, générique.
assert vwith["uv_project"] == "${{ inputs.uv_project }}"
assert inputs["uv_project"]["default"] == ""
assert "--uv-project" in raw and "IN_UV_PROJECT" in raw
ip = yaml.safe_load(open(wf + "/isa-pipeline.yml"))
for section in ip[True].values():
    if isinstance(section, dict) and "inputs" in section:
        assert section["inputs"]["uv_project"]["default"] == ""
assert ip["jobs"]["isa-verify"]["with"]["uv_project"] == "${{ inputs.uv_project }}"
assert str(ip[True]["workflow_call"]["inputs"]["raw_test_timeout_minutes"]["default"]) == "45"
assert ip["jobs"]["isa-verify"]["with"]["raw_test_timeout_minutes"] == "${{ inputs.raw_test_timeout_minutes }}"
assert '--uv-project "$IN_UV_PROJECT"' in open(wf + "/isa-pipeline.yml").read()
assert vwith["silence_seconds"] == "${{ inputs.silence_seconds }}"
assert vwith["timeout_margin_minutes"] == "${{ inputs.timeout_margin_minutes }}"
# fr-fullrun : le plafond remonte du dispatch jusqu'aux quatre jobs verify.
ff = yaml.safe_load(open(wf + "/fr-fullrun.yml"))
assert str(ff[True]["workflow_dispatch"]["inputs"]["raw_test_timeout_minutes"]["default"]) == "45"
ff_verify_jobs = [j for j in ff["jobs"].values()
                  if str(j.get("uses", "")).endswith(("-parallel.yml", "-silas.yml", "-code-review.yml", "-forge-audit.yml"))
                  and "verify" in str(j.get("uses", ""))]
assert len(ff_verify_jobs) == 4, "fr-fullrun : %d job(s) verify attendu(s) 4" % len(ff_verify_jobs)
for j in ff_verify_jobs:
    assert j["with"]["raw_test_timeout_minutes"] == "${{ inputs.raw_test_timeout_minutes }}", \
        "fr-fullrun ne transmet pas raw_test_timeout_minutes à %s" % j.get("uses")

# fr-sign-verify : signatures sérialisées par dépôt+branche (sans annuler
# l'attente) et push fast-forward réessayé après fetch+rebase, borné à 3.
fsy = yaml.safe_load(open(wf + "/fr-sign-verify.yml"))
conc = fsy["concurrency"]
assert conc["group"] == "agent-${{ inputs.target_repo }}-${{ inputs.branch }}", \
    "fr-sign-verify : concurrency doit sérialiser par dépôt+branche (sans feature)"
assert conc["cancel-in-progress"] is False, \
    "fr-sign-verify : ne doit pas annuler les signatures en attente"
sign_steps = fsy["jobs"]["sign"]["steps"]
sign_step = next((st for st in sign_steps
                  if "Signer l'étape 5" in (st.get("name") or "")), None)
assert sign_step is not None, "fr-sign-verify : step de signature absent"
sign_run = sign_step.get("run", "")
for needle in ("max_attempts=3", "attempt=1", "fetch --no-tags origin",
               "rebase FETCH_HEAD", "push --no-verify", "refs/heads/$IN_BRANCH",
               "HEAD:refs/heads/$IN_BRANCH"):
    assert needle in sign_run, "fr-sign-verify : push fast-forward incomplet : %r" % needle
for banned in ("--force", "--force-with-lease", "push -f ", "+HEAD:refs/heads/"):
    assert banned not in sign_run, "fr-sign-verify : force-push interdit : %r" % banned

# Max / close-max : chain_phase=verify mais agent=max — hors filtre raw-tests.
# Prouve que les étapes max/close-max ne matchent pas le filtre de rôles.
raw_cond = str(raw_steps[i_raw].get("if", "")) + str(raw_job.get("if", "")) + str(val)
assert "IN_AGENT == 'code-review'" in raw_cond or "code-review" in raw_cond
assert "TARGET_AGENT == 'Forge'" in raw_cond or "Forge" in raw_cond
assert "TARGET_AGENT == 'Silas'" in raw_cond or "Silas" in raw_cond
# Le job séparé ne tourne que quand raw_tests_applies est vrai (calculé en validation).
assert "raw_tests_applies" in str(raw_job.get("if", ""))
for name, agent_key, target_key in (
    ("fr-max-parallel.yml", "agent", "target_agent"),
    ("fr-close-max.yml", "agent", "target_agent"),
):
    p = wf + "/" + name
    w = yaml.safe_load(open(p))
    # Job qui appelle _agent-run avec chain_phase verify
    jobs = w["jobs"]
    found = False
    for jname, job in jobs.items():
        with_ = job.get("with") or {}
        if with_.get("chain_phase") != "verify":
            continue
        found = True
        agent = with_.get(agent_key, "")
        target = with_.get(target_key, "")
        # Expressions GitHub possibles (matrix) ou littéraux max / Max
        agent_s = str(agent)
        target_s = str(target)
        is_verify_role = (
            agent_s == "code-review"
            or "code-review" in agent_s and "matrix" not in agent_s
            or target_s in ("Forge", "Silas", "code-reviewer")
        )
        # max_feature utilise matrix.agent (=max) ; close-max utilise agent: max
        if "matrix" in agent_s:
            # fr-max-parallel : matrice max, pas un rôle verify raw-tests
            assert "matrix.agent" in agent_s, "%s agent matrice inattendu : %s" % (name, agent_s)
            # Le filtre workflow exige code-review|Forge|Silas — max ne match pas
            assert agent_s != "code-review"
        else:
            assert agent_s == "max" or target_s == "Max", \
                "%s devrait être max/Max, obtenu agent=%r target=%r" % (name, agent_s, target_s)
            assert not is_verify_role, "%s ne doit pas être un rôle raw-tests" % name
        # Simulation du filtre : max n'active pas la porte
        sim_agent = "max" if "matrix" in agent_s or agent_s == "max" else agent_s
        sim_target = "Max" if sim_agent == "max" else target_s
        matches = (sim_agent == "code-review" or sim_target in ("Forge", "Silas"))
        assert not matches, \
            "%s serait bloqué à tort par raw-tests (agent=%s target=%s)" % (name, sim_agent, sim_target)
    assert found, "%s sans job chain_phase=verify" % name

print("OK   verify par feature branché : feature, mécanique, cache verify/*, quota, rôles et _next")
PY

echo "PASS verify-workflow-test : workflows verify par feature"
