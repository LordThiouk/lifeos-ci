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
               "--dir \"$sealed_work\"", "--out -", "freeze-git.sh",
               "/opt/lifeos-raw-tests/cmds", "/opt/lifeos-raw-tests/work",
               "/opt/lifeos-raw-tests/git", "/opt/lifeos-raw-tests/raw-tests.log",
               "chmod 0555", "VERIFY_RAW_TESTS_BIN", "--require-sealed-dir",
               "--check-repo", "--expect-head", "STATE_DIR/bases",
               'bash -c \'cd -- "$1"', "uv-sync", "sudo tee"):
    assert needle in raw, "tests bruts incomplets : %r" % needle
assert "git -C target archive" not in raw, "ne plus archiver depuis target post-agent"
assert 'bash -c "cd \\"$proj\\"' not in raw and "cd \\\"$proj\\\"" not in raw, \
    "N4: pas d'interpolation $proj dans bash -c"
# R6 : sync sur copie jetable — jamais chown de sealed_work au runner.
assert 'chown -R "$(id -u):$(id -g)" "$sealed_work"' not in raw, \
    "R6: ne jamais chown l'arbre scellé au runner"
assert "sync_tmp" in raw and 'chown -R "$(id -u):$(id -g)" "$sync_tmp"' in raw, \
    "R6: uv sync doit tourner dans une copie jetable"
assert "mktemp \"$RUNNER_TEMP/raw-tests" not in raw and "raw_tmp=$(mktemp" not in raw, \
    "R5: pas de log mktemp sous RUNNER_TEMP"
assert "--prompt" not in raw, "tests bruts ne doivent plus lire le prompt"
# Régénération post-agent depuis bare figé (pas working tree / config cible).
assert "expect_head:$IN_ISA" in raw or "${expect_head}:$IN_ISA" in raw, \
    "cmds-file doit être régénéré depuis SHA pré-agent"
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
assert "test-cmds" in prompt, "prompt verify doit lister les cmds (info agent)"
assert "printf 'verify-test-cmd:" not in prompt \
    and 'printf "verify-test-cmd:' not in prompt \
    and "verify-test-cmd: %s" not in prompt, \
    "ne plus écrire le préfixe magique verify-test-cmd: dans le prompt"
# cmds exécutables ne sont plus écrits au prompt-time dans RUNNER_TEMP
assert "verify-test-cmds.txt" not in prompt or "hors prompt" in prompt
inject_run = steps[idx("Injecter les contrôles mécaniques")].get("run", "")
assert "chmod a-w" in inject_run and "prompt.md" in inject_run, \
    "chmod a-w prompt.md après injection mécanique"
i_uv = idx("Installer uv (raw-tests verify)")
assert i_oc < i_uv < i_raw, "uv doit être installé après opencode et avant les tests bruts"
uv_run = steps[i_uv].get("run", "")
assert "install-sealed-uv.sh" in uv_run, "uv doit passer par install-sealed-uv.sh"
assert "UV_SHA256" in uv_run and "UV_VERSION" in uv_run, "uv doit être épinglé version+sha"
assert "command -v uv" not in uv_run and "$(command -v uv)" not in uv_run \
    and "uv_src=" not in uv_run, "jamais résoudre uv via PATH (faux uv blanchi)"
assert "astral.sh/uv/install.sh" not in uv_run, "pas d'install.sh non vérifié"
assert "/opt/lifeos-raw-tests/bin" in uv_run and "VERIFY_RAW_TESTS_BIN" in uv_run, \
    "uv doit être scellé hors ~/.local/bin"
assert '>> "$GITHUB_ENV"' not in uv_run, \
    "ne pas propager VERIFY_RAW_TESTS_BIN via GITHUB_ENV (isolation critique)"
assert "sealed_bin" in uv_run, "install uv doit utiliser un bin scellé"
raw_run = steps[i_raw].get("run", "")
assert "freeze-git.sh" in raw_run and "archive" in raw_run and "setpriv" in raw_run, \
    "checkout scellé via freeze-git + setpriv requis"
assert "no-new-privs" in raw_run, "raw-tests sous setpriv --no-new-privs"
assert "--dir target" not in raw_run, "ne plus exécuter sur target agent-modifiable"
assert "/opt/lifeos-raw-tests/raw-tests.log" in raw_run and "sudo tee" in raw_run, \
    "R5: log brut écrit directement en root (sudo tee)"
# Freeze pré-agent
bases = steps[idx("Enregistrer l'état de départ (root, hors portée de l'agent)")].get("run", "")
assert "freeze-git.sh" in bases and "/opt/lifeos-raw-tests/git" in bases, \
    "N3b: objets git figés avant agent"
# Utilisateur agent dédié (gpasswd session inutile)
tools = steps[idx("Outils de confiance figés (root, avant opencode)")].get("run", "")
assert "useradd" in tools and "ocagent" in tools, "créer utilisateur agent dédié"
assert "gpasswd -d" not in tools and "deluser" not in tools, \
    "ne plus retirer le runner du groupe docker en session"
assert "--clear-groups" in tools and "id -G" in tools and "docker_gid" in tools, \
    "B1: preuve clear-groups/id -G dans Outils (avant préflight)"
assert "--init-groups" not in tools, "B1: init-groups interdit dans Outils"
oc_run = steps[i_oc].get("run", "")
assert "setpriv" in oc_run and "no-new-privs" in oc_run, \
    "opencode doit tourner sous setpriv --no-new-privs"
assert "--reuid=" in oc_run and "--regid=" in oc_run and "--clear-groups" in oc_run, \
    "B1: sudo setpriv reuid/regid/clear-groups pour uid agent"
assert "--init-groups" not in oc_run, "B1: init-groups interdit (clear-groups)"
assert "id -G" in oc_run and "docker_gid" in oc_run, \
    "B1: preuve id -G processus sans docker"
assert "sudo -n /usr/bin/setpriv" in oc_run, "R5: setpriv via sudo (CAP_SETUID)"
assert "/tmp/lifeos-ocagent" in oc_run, "R5: sandbox agent sous /tmp/lifeos-ocagent"
assert "ensure_traverse" in oc_run, "R5: o+x parents jusqu'à target"
assert "UV_CACHE_DIR" in raw_run, "R6: UV_CACHE_DIR (pas HOME=/nonexistent pour uv)"
assert "pytest --version" in raw_run, "R6: preuve pytest après uv sync"
assert "uv sync --frozen --group dev --no-editable" not in raw_run \
    and "uv sync --group dev --no-editable" not in raw_run, \
    "R6b: sync --no-editable interdit (data files via Path(__file__))"
assert "pytest inutilisable après relocate" in raw_run, \
    "R6b: relocate shebang/.pth + preuve env-i après copie sealed"
assert "relocate-venv-prefix.py" in raw_run, "R6b: relocate-venv-prefix.py manquant"
assert "pkill -KILL -u" in oc_run, "R5: tuer tout l'uid agent après exécution"
assert "processus agent encore vivant" in oc_run, "R5: échec si process survivant"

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
               "verify-raw-tests.sh", "empty-hash", "raw-gate.txt", "verdict=BLOCK", "::error::",
               "raw_tests_role", "code-review", "Forge", "Silas"):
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
