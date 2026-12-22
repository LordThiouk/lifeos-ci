#!/usr/bin/env bash
# Garde-fous de rôle : Serena/Vera limitées au plan/ISA/doc, cohérence des
# sous-agents par étape, blocage avant commit/push du code produit.
#   opencode/tests/role-guards-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

script="$here/role-guard.sh"
[ -x "$script" ] || ko "role-guard.sh manquant ou non exécutable"
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0

# --- 1. chemins autorisés/interdits pour les rôles plan ---
for role in serena vera; do
  for p in ISA.md docs/plan.md prompts/step.md MEMORY/WORK/x/plan.md notes.txt; do
    bash "$script" allowed-path --role "$role" --path "$p" >/dev/null 2>&1 \
      || { echo "FAIL 1 $role devrait autoriser $p"; fail=1; }
  done
  for p in src/app.ts tests/a.test.js package.json config.yml script.sh main.py "src/ISA.md/../x" ; do
    # un nom contenant ISA.md ailleurs n'est pas l'ISA : refusé sauf document texte
    case "$p" in
      *.sh|*.py|*.ts|*.js|*.json|*.yml) ;;
      *) continue ;;
    esac
    bash "$script" allowed-path --role "$role" --path "$p" >/dev/null 2>&1 \
      && { echo "FAIL 1 $role ne doit pas autoriser $p"; fail=1; }
  done
done
bash "$script" allowed-path --role serena --path "feature/ISA.md" >/dev/null 2>&1 \
  || { echo "FAIL 1 ISA.md doit être autorisé"; fail=1; }
bash "$script" allowed-path --role serena --path "src/code.ts" >/dev/null 2>&1 \
  && { echo "FAIL 1 code source accepté"; fail=1; }
ok "allowed-path : ISA/plan/doc seulement, code produit refusé"

# --- 2. worktree / commits : Serena ne peut pas commiter ni pousser de code ---
repo="$T/repo"
mkdir -p "$repo/src" "$repo/tests" "$repo/docs"
cd "$repo" || exit 1
git init -q
git config user.email test@example.invalid
git config user.name test
printf '# ISA\n' > ISA.md
printf 'export const x = 1\n' > src/app.ts
printf '# doc\n' > docs/plan.md
git add -A && git commit -qm base
base=$(git rev-parse HEAD)

# Modification ISA/doc seule : autorisée.
printf '\n- plan\n' >> ISA.md
printf 'detail\n' >> docs/plan.md
bash "$script" worktree --role serena --repo "$repo" --base "$base" --isa ISA.md >/dev/null 2>&1 \
  || { echo "FAIL 2 modification ISA/doc refusée"; fail=1; }
git add -A && git commit -qm plan
bash "$script" paths --role serena --repo "$repo" --base "$base" --head HEAD --isa ISA.md >/dev/null 2>&1 \
  || { echo "FAIL 2 commit plan refusé"; fail=1; }

# Modification de code produit non commitée : refusée.
printf '\n// hack\n' >> src/app.ts
bash "$script" worktree --role serena --repo "$repo" --base "$base" --isa ISA.md >/dev/null 2>&1 \
  && { echo "FAIL 2 code produit non commité accepté"; fail=1; }
git checkout -q -- src/app.ts

# Code produit commité par l'agent : refusé aussi (paths + worktree).
printf '\n// hack\n' >> src/app.ts
git add -A && git commit -qm code
bash "$script" paths --role serena --repo "$repo" --base "$base" --head HEAD --isa ISA.md >/dev/null 2>&1 \
  && { echo "FAIL 2 commit de code produit accepté"; fail=1; }
bash "$script" worktree --role serena --repo "$repo" --base "$base" --isa ISA.md >/dev/null 2>&1 \
  && { echo "FAIL 2 worktree avec commit de code accepté"; fail=1; }
bash "$script" paths --role vera --repo "$repo" --base "$base" --head HEAD --isa ISA.md >/dev/null 2>&1 \
  && { echo "FAIL 2 Vera autorisée à modifier du code"; fail=1; }
git reset -q --hard "$base" >/dev/null 2>&1
# Fichier de test non suivi : refusé.
printf 'test\n' > tests/new.test.js
bash "$script" worktree --role serena --repo "$repo" --base "$base" --isa ISA.md >/dev/null 2>&1 \
  && { echo "FAIL 2 fichier de test non suivi accepté"; fail=1; }
rm -f tests/new.test.js
ok "garde-fou worktree/commits : code produit refusé pour Serena et Vera"

# --- 3. cohérence des sous-agents par étape ---
check_ok() {
  bash "$script" step "$1" "$2" "$3" "$4" >/dev/null 2>&1 \
    || { echo "FAIL 3 combinaison valide refusée : $*"; fail=1; }
}
check_ko() {
  bash "$script" step "$1" "$2" "$3" "$4" >/dev/null 2>&1 \
    && { echo "FAIL 3 combinaison incohérente acceptée : $*"; fail=1; }
}
check_ok task "" "" ""
check_ko vera "" "" ""
check_ko vera "" plan 2
check_ko silas "" verify 5
check_ko max "" verify 6
check_ko inconnu Foo "" ""
check_ko inconnu "" "" ""
check_ok vera Vera plan 2
check_ok vera Algorithm plan 2
check_ok serena Architect plan serena
check_ok aditi-ui Designer build 4
check_ok engineer Engineer build 4
check_ok anvil Anvil build 4
check_ok forge-code Forge build 4
check_ok code-review code-reviewer verify 5
check_ok forge-audit Forge verify 5
check_ok silas Silas verify 5
check_ok max Max verify 6
check_ko serena Architect build 4
check_ko serena Engineer plan serena
check_ko vera Architect plan 2
check_ko vera "" build 4
check_ko engineer Designer build 4
check_ko code-review Silas verify 5
check_ko max Max plan 6
ok "step : chaque étape n'accepte que ses sous-agents dédiés"

# --- 4. branchement workflow : validation, permissions, push, wippush ---
wf="$here/../.github/workflows/_agent-run.yml"
cfg="$here/config/opencode.json"
python3 - "$wf" "$cfg" <<'PY' || exit 1
import sys, json, yaml
y = yaml.safe_load(open(sys.argv[1]))
steps = y["jobs"]["run"]["steps"]
def step(name):
    for s in steps:
        if name in s.get("name", ""):
            return s
    raise AssertionError("step introuvable : " + name)

val = step("Validation des entrées")["run"]
assert 'role-guard.sh" step' in val, "validation sans garde-fou de rôle par étape"
assert 'garde-fou de rôle' in val

cfgrun = step("Configurer opencode et git")["run"]
assert 'serena|vera)' in cfgrun, "permissions plan non restreintes"
assert '"*": "deny"' in cfgrun and '**/ISA.md' in cfgrun, \
    "allowlist edit ISA/plan absente de la config runner"

push = step("Porte gitleaks, garde-fou, push")["run"]
assert 'role-guard.sh" worktree' in push, "push sans garde-fou de rôle"
assert '--role "$IN_AGENT"' in push and 'fail "$r : garde-fou de rôle' in push, \
    "garde-fou push non fail-closed"
i_guard = push.index('role-guard.sh" worktree')
i_wip = push.index('wip_commit "$r" "$dir" "$IN_BRANCH"')
assert i_guard < i_wip, "garde-fou après le commit du travail partiel"

ref = json.load(open(sys.argv[2]))
arch = ref["agent"]["Architect"]["permission"]["edit"]
assert isinstance(arch, dict) and arch.get("*") == "deny", \
    "Architect (Serena) doit garder edit * deny"
assert arch.get("**/ISA.md") == "allow", "Architect doit pouvoir écrire l'ISA"
print("OK   workflow : rôle validé, permissions plan restreintes, guard avant commit/push")
PY

# wippush : le push périodique ne doit pas contourner le garde-fou de rôle.
grep -q 'WIP_ROLE' "$here/wippush.sh" || { echo "FAIL 4 wippush sans WIP_ROLE"; fail=1; }
grep -q 'WIP_ROLE_GUARD' "$here/wippush.sh" || { echo "FAIL 4 wippush sans WIP_ROLE_GUARD"; fail=1; }
grep -q 'role-guard.sh' "$here/../.github/workflows/_agent-run.yml" \
  || { echo "FAIL 4 waveform sans role-guard"; fail=1; }
ok "wippush : garde-fou de rôle aussi sur les pushes périodiques"

# Workflows FullRun : cibles cohérentes.
python3 - "$here/../.github/workflows" <<'PY' || exit 1
import sys, os, yaml
base = sys.argv[1]
def wf(name):
    return yaml.safe_load(open(os.path.join(base, name)))
s = wf("fr-plan-serena.yml")["jobs"]["run"]["with"]
assert s["agent"] == "serena" and s["target_agent"] == "Architect"
assert s["chain_phase"] == "plan" and s["stop_after_step"] == "serena"
assert s["sign_vera_carry"] is True
v = wf("fr-plan-vera.yml")["jobs"]["run"]["with"]
assert v["agent"] == "vera" and v.get("target_agent") == "Algorithm", "Vera sans sous-agent dédié (target_agent Algorithm obligatoire)"
for name, agent in (("fr-verify-parallel.yml", "code-review"), ("fr-max-parallel.yml", "max")):
    jobs = wf(name)["jobs"]
    assert any(isinstance(j, dict) and isinstance(j.get("with"), dict)
               and j["with"].get("read_only_target") is True for j in jobs.values()), \
        name + " : read_only_target absent"
print("OK   workflows : Serena/Architect, Vera, verify/max en lecture seule")
PY

[ "$fail" -eq 0 ] || exit 1
echo "PASS role-guards : garde-fous de rôle par étape"
