#!/usr/bin/env bash
# Vérifie la fusion du bloc "agent" dans la config opencode du runner, le mode
# primary des agents FullRun, l'alias Forge, et l'échec clair sur un agent
# inconnu ou une fiche absente.
#   opencode/tests/agents-load-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"
tmp=$(mktemp -d) || exit 1
trap 'chmod -R u+w "$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT

command -v jq >/dev/null 2>&1 || ko "jq requis pour ce test"
src="$here/config/opencode.json"
merge="$here/merge-agents.sh"
check="$here/check-agent.sh"
[ -f "$src" ] || ko "config source introuvable : $src"
[ -f "$merge" ] || ko "merge-agents.sh introuvable"
[ -f "$check" ] || ko "check-agent.sh introuvable"

# Config CI minimale : ses clés (permissions, mcp, ...) doivent survivre.
cat > "$tmp/ci.json" <<'JSON'
{
  "$schema": "https://opencode.ai/config.json",
  "autoupdate": false,
  "share": "disabled",
  "mcp": {},
  "permission": {
    "doom_loop": "deny",
    "bash": {"*": "allow", "git push*": "deny", "gh *": "deny"}
  }
}
JSON
# Copie intacte : sert à simuler la config d'un run task (aucune fusion .agent).
cp "$tmp/ci.json" "$tmp/ci-base.json"

# Liste réelle du workflow : une copie ici pourrait diverger sans qu'aucun test ne le voie.
wf="$here/../.github/workflows/_agent-run.yml"
[ -f "$wf" ] || ko "workflow introuvable : $wf"
read -r -a agents <<< "$(sed -nE 's/^ *fullrun_agents=\(([^)]*)\)$/\1/p' "$wf")"
[ "${#agents[@]}" -gt 0 ] || ko "liste fullrun_agents introuvable dans $wf"
bash "$merge" "$src" "$tmp/ci.json" "${agents[@]}" > "$tmp/merge.out" 2>&1 \
  || ko "merge-agents.sh a échoué : $(cat "$tmp/merge.out")"

# --- 1. bloc agent fusionné, agents FullRun en mode primary -----------------
for a in "${agents[@]}"; do
  mode=$(jq -r --arg a "$a" '.agent[$a].mode // ""' "$tmp/ci.json")
  [ "$mode" = primary ] || ko "agent $a absent ou mode != primary (mode=$mode)"
done
ok "bloc agent fusionné, ${#agents[@]} agents FullRun en mode primary"

# --- 2. Forge présent en alias de ForgeContext, fiche Forge.md --------------
forge_prompt=$(jq -r '.agent.Forge.prompt // ""' "$tmp/ci.json")
[ "$forge_prompt" = '{file:{env:HOME}/.claude/agents/Forge.md}' ] \
  || ko "prompt Forge inattendu : $forge_prompt"
[ "$(jq -r '.agent.Forge.mode' "$tmp/ci.json")" = primary ] \
  || ko "Forge n'est pas en mode primary"
ok "Forge présent (alias ForgeContext, fiche Forge.md, mode primary)"

# --- 3. permissions et clés CI intactes (la fusion ne touche que .agent) ----
[ "$(jq -r '.permission.doom_loop' "$tmp/ci.json")" = deny ] \
  || ko "permission doom_loop modifiée"
[ "$(jq -r '.permission.bash["git push*"]' "$tmp/ci.json")" = deny ] \
  || ko "permission git push modifiée"
[ "$(jq -r '.permission.bash["gh *"]' "$tmp/ci.json")" = deny ] \
  || ko "permission gh modifiée"
[ "$(jq -c '.mcp' "$tmp/ci.json")" = '{}' ] || ko "clé mcp modifiée"
[ "$(jq -r '.autoupdate' "$tmp/ci.json")" = false ] || ko "clé autoupdate modifiée"
ok "permissions et clés CI conservées (seul .agent est fusionné)"

# --- 4. fiches présentes : agent/fiche/mode acceptés ------------------------
mkdir -p "$tmp/agents"
for a in "${agents[@]}"; do
  printf -- '---\nname: %s\n---\n' "$a" > "$tmp/agents/$a.md"
done
for a in "${agents[@]}"; do
  out=$(bash "$check" "$tmp/ci.json" "$tmp/agents" "$a" 2>&1) \
    || ko "check-agent.sh refuse $a : $out"
  printf '%s\n' "$out" | grep -qx "Agent FullRun : $a" \
    || ko "log check-agent incomplet pour $a : $out"
  printf '%s\n' "$out" | grep -qx "Mode : primary" \
    || ko "mode non affiché pour $a : $out"
done
ok "check-agent.sh accepte les agents FullRun et affiche agent/fiche/mode"

# --- 5. agent inconnu : échec clair ----------------------------------------
rc=0
out=$(bash "$check" "$tmp/ci.json" "$tmp/agents" Nope 2>&1) || rc=$?
[ "$rc" -ne 0 ] || ko "agent inconnu accepté"
printf '%s\n' "$out" | grep -q "::error::agent 'Nope' absent" \
  || ko "message d'erreur agent inconnu absent : $out"
ok "agent inconnu refusé (exit $rc, ::error::)"

# --- 6. fiche absente : échec clair ----------------------------------------
rm -f "$tmp/agents/Forge.md"
rc=0
out=$(bash "$check" "$tmp/ci.json" "$tmp/agents" Forge 2>&1) || rc=$?
[ "$rc" -ne 0 ] || ko "agent sans fiche accepté"
printf '%s\n' "$out" | grep -q "::error::fiche absente" \
  || ko "message d'erreur fiche absente absent : $out"
ok "fiche absente refusée (exit $rc, ::error::)"

# --- 7. workflow : fusion .agent réservée aux runs FullRun -----------------
# La régression B1 venait d'une fusion exécutée aussi pour agent: task, alors
# que les fiches ~/.claude/agents et le prompt Nix ne sont préparés que pour
# les FullRun. Le garde-fou doit rester dans le workflow.
python3 - "$wf" <<'PY' || ko "workflow : fusion .agent non réservée aux runs FullRun"
import sys
import yaml

y = yaml.safe_load(open(sys.argv[1]))
steps = y["jobs"]["run"]["steps"]

def step(needle):
    for s in steps:
        if needle in s.get("name", ""):
            return s
    raise AssertionError("step introuvable : %s" % needle)

prep = step("Préparer le socle ISA")
assert "task" in str(prep.get("if", "")), \
    "le socle ISA (fiches, prompt Nix) doit rester réservé aux FullRun"

cfg = step("Configurer opencode et git")
run = cfg["run"]
guard = 'if [ "${IN_AGENT:-}" != task ]; then'
merge = 'merge-agents.sh'
assert merge in run, "merge-agents.sh absent de la config opencode"
assert guard in run, "garde-fou task absent autour de la fusion"
assert run.index(guard) < run.index(merge), "fusion .agent avant le garde-fou task"
assert run.rindex("fi") > run.index(merge), "garde-fou task non refermé après la fusion"
print("OK   workflow : fusion .agent conditionnée à IN_AGENT != task")
PY

# --- 8. chemin task : aucune référence de fichier à charger ----------------
# Un run task ne fusionne pas le bloc .agent (garde-fou vérifié ci-dessus) :
# sa config ne contient donc aucune référence {file:...} vers des fiches ou le
# prompt Nix absents.
cp "$tmp/ci-base.json" "$tmp/task.json"
[ -z "$(jq -r '.agent // empty' "$tmp/task.json")" ] \
  || ko "un run task ne doit pas embarquer de bloc .agent"
task_refs=$(jq -r '.. | strings | select(startswith("{file:"))' "$tmp/task.json")
[ -z "$task_refs" ] || ko "référence de fichier dans la config task : $task_refs"
ok "chemin task : config sans .agent, aucune référence de fichier (pas de bad file reference)"

# --- 9. chaque agent exigé est chargé --------------------------------------
# Un workflow peut exiger un agent (target_agent) que _agent-run.yml ne charge
# pas : le run échoue alors avant de démarrer. Agents exigés = target_agent
# fixes de tous les workflows + agents autorisés à chaque étape (les grilles
# passent matrix.target_agent, choisi parmi ces derniers).
required=$(
  {
    python3 - "$here/../.github/workflows" <<'PY'
import glob
import os
import sys
import yaml

for path in sorted(glob.glob(os.path.join(sys.argv[1], "*.yml"))):
    jobs = (yaml.safe_load(open(path)) or {}).get("jobs") or {}
    for job in jobs.values():
        if str(job.get("uses", "")).endswith("_agent-run.yml"):
            target = str((job.get("with") or {}).get("target_agent") or "")
            if target and not target.startswith("${{"):
                print(target)
PY
    for step in 0 1 2 3 4 5 6 7; do
      bash "$here/step-agents.sh" "$step" | tr ',' '\n'
    done
  } | sed 's/^Aditi$/Designer/' | sort -u # Aditi : alias du même agent
)
[ "$(printf '%s\n' "$required" | grep -c .)" -ge 5 ] || ko "agents exigés illisibles : $required"
while read -r a; do
  grep -qx -- "$a" <<< "$(printf '%s\n' "${agents[@]}")" \
    || ko "agent $a exigé par un workflow ou une étape, mais absent de fullrun_agents (_agent-run.yml)"
done <<< "$required"
ok "chaque agent exigé par un workflow ou une étape est chargé ($(printf '%s\n' "$required" | grep -c .) agents)"
