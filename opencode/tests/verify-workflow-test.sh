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
i_merged = idx("Commits cités appartenant à une PR fusionnée")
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
role_needles = ("code-review", "Forge", "Silas")
for label, st in (("Tests bruts", steps[i_raw]), ("Porte sortie brute", steps[i_rawgate])):
    cond = str(st.get("if", ""))
    assert "always()" in cond and "read_only_target" in cond \
        and "CHAIN_PHASE" in cond and "verify" in cond, \
        "%s non conditionné au verify" % label
    for role in role_needles:
        assert role in cond, "%s sans filtre rôle %r" % (label, role)
raw = steps[i_raw].get("run", "")
for needle in ("verify-raw-tests.sh", "run", "--cmds-file", "verify-test-cmds.txt",
               "--dir target", "--out", "--timeout-min", "IN_RAW_TEST_TIMEOUT_MIN"):
    assert needle in raw, "tests bruts incomplets : %r" % needle
assert "--prompt" not in raw, "tests bruts ne doivent plus lire le prompt"
# Jamais de validation via le log opencode (prompt / texte modèle).
for banned in ("redact-log.sh", "opencode.log", "Sortie opencode", "extract-cmds"):
    assert banned not in raw, "tests bruts ne doivent plus lire opencode : %r" % banned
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
assert "test-cmds" in prompt and "verify-test-cmds.txt" in prompt, \
    "prompt verify doit générer le fichier de commandes scellé"
assert "STATE_DIR/bases" in prompt and "git -C target show" in prompt, \
    "commandes générées depuis l'ISA à la base figée"
assert "0444" in prompt, "fichier de commandes scellé en 0444 root"

# Entrées configurables (défauts rétrocompatibles)
for key, default in (("raw_test_timeout_minutes", "45"),
                     ("verify_raw_timeout_minutes", ""),
                     ("silence_seconds", "360"),
                     ("timeout_margin_minutes", "5")):
    assert str(inputs[key]["default"]) == default, "défaut %s != %s" % (key, default)
assert "IN_RAW_TEST_TIMEOUT_MIN" in raw
# Valeur vide tolérée : silence_seconds et raw_test_timeout_minutes retombent
# sur leurs défauts (360 / 45), sans GITHUB_ENV (état hors de portée de l'agent).
for needle in ("IN_SILENCE_SEC:-360", "IN_RAW_TEST_TIMEOUT_MIN:-45"):
    assert needle in val, "validation sans repli par défaut : %r" % needle
assert '>> "$GITHUB_ENV"' not in val, "la validation ne doit plus écrire dans GITHUB_ENV"
oc_env = steps[i_oc].get("env", {}) or {}
assert "OC_SILENCE_SEC" in oc_env, "silence watchdog non configurable"
oc_run = steps[i_oc].get("run", "")
assert "IN_TIMEOUT_MARGIN_MIN" in oc_run, "budget interne non configurable"
mech = steps[i_mech].get("run", "")
for needle in ("verify-mech-checks.sh", "--feature", "--json", "origin/main",
               "--raw-test-timeout-min", "IN_RAW_TEST_TIMEOUT_MIN"):
    assert needle in mech, "mécanique incomplet : %r" % needle
assert "IN_VERIFY_RAW_TIMEOUT_MIN:-${IN_RAW_TEST_TIMEOUT_MIN:-45}" in raw
assert "IN_VERIFY_RAW_TIMEOUT_MIN:-${IN_RAW_TEST_TIMEOUT_MIN:-45}" in mech
inject = steps[idx("Injecter les contrôles mécaniques")].get("run", "")
assert i_merged < i_mech and "--merged-commits" in mech
assert "GH_TOKEN" in steps[i_merged]["env"]
assert "TOKEN" not in str(steps[i_mech].get("env", {})), "le contrôle exécute les tests de la cible : pas de jeton"
assert "mech.md" in inject and "prompt.md" in inject

# uv générique : détection cible/commandes avant installation épinglée, visible
# dans le PATH minimal (/usr/local/bin) de verify-raw-tests.sh et opencode.
i_detect_uv = idx("Détecter uv")
i_install_uv = idx("Installer uv")
assert i_detect_uv < i_install_uv < i_oc, "uv doit être détecté et installé avant opencode"
detect_uv = steps[i_detect_uv].get("run", "")
for needle in ("uv.lock", "pyproject.toml", "verify-test-cmds.txt", "used="):
    assert needle in detect_uv, "détection uv incomplète : %r" % needle
assert str(steps[i_install_uv].get("if", "")) == "steps.detect_uv.outputs.used == 'true'"
install_uv = steps[i_install_uv].get("run", "")
for needle in ("UV_VERSION", "UV_SHA256", "sha256sum -c",
               "astral-sh/uv/releases/download", "/usr/local/bin/uv"):
    assert needle in install_uv, "installation uv incomplète : %r" % needle
for key in ("UV_VERSION", "UV_SHA256"):
    assert key in y["env"], "version/sha256 uv non épinglés : %r" % key

oc = steps[i_oc]
assert "verdictcache.outputs.cached" in str(oc.get("if", "")), "opencode doit être sauté si PASS en cache"

cache = steps[i_cache].get("run", "")
for needle in ("verify/$slug", "verify-verdict.sh", "get", "cached-task-done.md",
               "verify-raw-tests.sh", "empty-hash"):
    assert needle in cache, "cache incomplet : %r" % needle

persist = steps[i_persist].get("run", "")
for needle in ("from-task-done", "verify-verdict.sh", "put", "files-hash",
               "verify-raw-tests.sh", "empty-hash", "raw-gate.txt", "verdict=BLOCK", "::error::",
               "raw_tests_role", "code-review", "Forge", "Silas"):
    assert needle in persist, "persistance incomplète : %r" % needle
for label, src in (("cache", cache), ("persist", persist)):
    assert '--repo "$GITHUB_WORKSPACE/target"' in src, "%s: --repo doit être absolu" % label
    assert "--repo target" not in src, "%s: --repo relatif encore présent" % label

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
raw_cond = str(steps[i_raw].get("if", ""))
assert "IN_AGENT == 'code-review'" in raw_cond
assert "TARGET_AGENT == 'Forge'" in raw_cond
assert "TARGET_AGENT == 'Silas'" in raw_cond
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
