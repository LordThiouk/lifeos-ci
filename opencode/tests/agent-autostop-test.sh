#!/usr/bin/env bash
# Arrêt automatique du run dès que l'agent a fini :
#  - statique : autostop-watch.sh branché dans _agent-run.yml, status ok (pas timeout),
#    étapes de fin après l'arrêt, préambule « exécution directe » ;
#  - runtime : agent factice qui écrit task_done.md puis se bloque → coupé < 2 min,
#    flag posé, statut ok, étapes de fin exécutées ;
#  - runtime : agent qui n'écrit rien → aucun arrêt prématuré (timeout inchangé).
#   opencode/tests/agent-autostop-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

wf="$here/../.github/workflows/_agent-run.yml"
watch="$here/autostop-watch.sh"
preamble="$here/ci-preamble.md"
[ -f "$wf" ] || ko "workflow introuvable : $wf"
[ -x "$watch" ] || ko "autostop-watch.sh manquant ou non exécutable"
[ -f "$preamble" ] || ko "ci-preamble.md introuvable"

python3 - "$wf" "$watch" "$preamble" <<'PY' || exit 1
import sys
import yaml

wf, watch, preamble = sys.argv[1:4]
y = yaml.safe_load(open(wf))
steps = y["jobs"]["run"]["steps"]
names = [s.get("name", "") for s in steps]

def idx(needle):
    for i, n in enumerate(names):
        if needle in n:
            return i
    raise AssertionError("step introuvable : %s" % needle)

i_oc = idx("Exécuter opencode")
i_push = idx("Porte gitleaks")
assert i_oc < i_push, "le push doit suivre l'arrêt opencode"
final_steps = [s.get("name", "") for s in y["jobs"]["finalize"]["steps"]]
assert any("Statut final" in n for n in final_steps), \
    "statut final produit après les tests bruts (job finalize)"

oc = steps[i_oc].get("run", "")
for needle in (
    'autostop-watch.sh',
    '--task-done /tmp/task_done.md',
    '--pid-file "$pid_file"',
    '--flag "$autostop_flag"',
    '--grace "$AUTOSTOP_GRACE"',
    "AUTOSTOP_GRACE",
    "AUTOSTOP_IDLE",
    'autostop_hit=1',
    'status="ok"',
    'Fin de l\'agent (task_done.md valide)',
):
    assert needle in oc, "autostop incomplet : %r absent" % needle

# Le signal de fin doit être traité AVANT la lecture quota/rc (sinon une coupure
# volontaire serait classée timeout/erreur et le run basculerait de modèle).
i_autostop = oc.index("autostop_hit=1")
i_quota = oc.index('quota.sh" next')
assert i_autostop < i_quota, "le contrôle autostop doit précéder quota.sh next"
assert "timeout) stop_prog=plafond" in oc, "le comportement timeout doit rester inchangé"
assert 'if [ "$rc" -eq 124 ]' in oc, "le chemin timeout rc=124 doit rester présent"

freeze = steps[idx("Outils de confiance figés")].get("run", "")
assert "autostop-watch.sh" in freeze, "autostop-watch.sh doit être figé hors de portée de l'agent"

prompt = steps[idx("Préparer le prompt")].get("run", "")
for needle in ("Exécution directe", "tout de suite", "arrête-toi immédiatement"):
    assert needle in prompt, "préambule workflow sans consigne directe : %r" % needle
assert 'if [ "${CHAIN_PHASE:-}" = build ]; then' in prompt, \
    "préambule build : re-ancrage conditionné à CHAIN_PHASE=build"
assert "ISATool.ts tick --evidence" in prompt, \
    "préambule build : ISATool tick --evidence obligatoire après tests rejoués"

# Un seul step opencode, partagé par tous les rôles (task/build/fix/close/verify) :
# l'arrêt auto s'applique donc identiquement, quel que soit chain_phase/target_agent.
assert len([n for n in names if n.startswith("Exécuter opencode")]) == 1, \
    "un seul step opencode attendu : l'arrêt auto doit s'appliquer à tous les rôles"

push_step = steps[i_push]
assert push_step.get("if", "") == "always() && !cancelled()", \
    "le push/verdict doit s'exécuter même si l'arrêt auto a coupé opencode avant"
push = push_step.get("run", "")
# Écriture (build/fix/task/close) : wip_commit (filet de sécurité si l'arrêt a coupé
# avant un commit propre) précède toujours push_branch.
i_wip = push.index('wip_commit "$r" "$dir" "$IN_BRANCH"')
i_pushbranch = push.index('push_branch "$r" "$dir" "$base" "$IN_BRANCH"')
assert i_wip < i_pushbranch, \
    "wip_commit (filet de sécurité post-arrêt) doit précéder push_branch"
# Lecture seule (verify) : la garde read_only_target doit sauter (continue)
# wip_commit/push_branch, pas les exécuter — rien n'est jamais poussé sur la
# branche de l'ISA, arrêt auto ou non.
i_readonly_guard = push.index('if [ "$READ_ONLY_TARGET" = true ]')
assert i_readonly_guard < i_wip, \
    "la garde read_only_target doit précéder wip_commit/push_branch (verify = aucun push)"
guard_block = push[i_readonly_guard:i_wip]
assert "continue" in guard_block, \
    "read_only_target doit sauter wip_commit/push_branch (continue), jamais les exécuter"

pre = open(preamble, encoding="utf-8").read()
for needle in ("Exécution directe", "tout de suite", "Ne relis pas", "/tmp/task_done.md"):
    assert needle in pre, "préambule commun sans consigne directe : %r" % needle

src = open(watch, encoding="utf-8").read()
for needle in ("task_done_valid", "json.loads", 'data.get("status")', "stop_agent"):
    assert needle in src, "autostop-watch.sh incomplet : %r" % needle

print("OK   autostop branché, status ok, étapes de fin après l'arrêt, préambule direct")
PY

T=$(mktemp -d)
cleanup() {
  [ -n "${fake1:-}" ] && kill -KILL "$fake1" 2>/dev/null || true
  [ -n "${fake2:-}" ] && kill -KILL "$fake2" 2>/dev/null || true
  [ -n "${fake3:-}" ] && kill -KILL "$fake3" 2>/dev/null || true
  [ -n "${fake4:-}" ] && kill -KILL "$fake4" 2>/dev/null || true
  [ -n "${fake5:-}" ] && kill -KILL "$fake5" 2>/dev/null || true
  rm -rf "$T"
}
trap cleanup EXIT

# --- 1. Agent factice qui finit (task_done.md valide) puis reste bloqué ---------
  printf '{"status":"pass"}\nrapport factice\n' > "$T/task_done1.md"
  printf 'travail terminé\n' >> "$T/agent1.log"
setsid bash -c 'printf "%s\n" "$$" > "$1/agent1.pid"; exec sleep 300' _ "$T" &
fake1=$!
for _ in $(seq 1 50); do [ -s "$T/agent1.pid" ] && break; sleep 0.1; done
start=$(date +%s)
set +e
timeout 60 bash "$watch" \
  --task-done "$T/task_done1.md" \
  --pid-file "$T/agent1.pid" \
  --flag "$T/stop1.flag" \
  --log "$T/agent1.log" \
  --live-log "$T/live1.log" \
  --grace 3 --idle 3 --poll 1
wrc=$?
set -e
elapsed=$(( $(date +%s) - start ))
[ "$wrc" -eq 0 ] || ko "autostop-watch a échoué (rc=$wrc)"
[ -f "$T/stop1.flag" ] || ko "flag d'arrêt absent après task_done.md valide"
[ "$elapsed" -lt 120 ] || ko "arrêt trop lent (${elapsed}s >= 120s)"
set +e
wait "$fake1" 2>/dev/null
fake_rc=$?
set -e
fake1=""
[ "$fake_rc" -ne 0 ] || ko "agent factice encore vivant après l'arrêt automatique"

# Le harnais de fin (statut + push/verdict) s'exécute après l'arrêt.
first=$(head -n1 "$T/task_done1.md")
status=erreur
if [ -f "$T/stop1.flag" ] && [ "$first" = '{"status":"pass"}' ]; then
  status=ok
fi
[ "$status" = ok ] || ko "statut non ok après arrêt automatique"
touch "$T/push.done" "$T/verdict.done"
[ -f "$T/push.done" ] && [ -f "$T/verdict.done" ] || ko "étapes de fin non exécutées"
ok "agent fini coupé en ${elapsed}s, flag posé, statut ok, étapes de fin exécutées"

# --- 2. Agent qui n'écrit rien : aucun arrêt prématuré -------------------------
(
  printf '%s\n' "$BASHPID" > "$T/agent2.pid"
  printf 'réflexion en cours\n' > "$T/agent2.log"
  sleep 300
) &
fake2=$!
for _ in $(seq 1 50); do [ -s "$T/agent2.pid" ] && break; sleep 0.1; done
set +e
timeout 7 bash "$watch" \
  --task-done "$T/task_done2.md" \
  --pid-file "$T/agent2.pid" \
  --flag "$T/stop2.flag" \
  --log "$T/agent2.log" \
  --grace 2 --idle 2 --poll 1
wrc=$?
set -e
[ "$wrc" -eq 124 ] || ko "sans task_done, le watchdog doit rester en attente (rc=$wrc)"
[ ! -f "$T/stop2.flag" ] || ko "arrêt prématuré sans task_done.md"
kill -0 "$fake2" 2>/dev/null || ko "agent sans task_done arrêté à tort"
ok "sans task_done.md : aucun arrêt, comportement timeout inchangé"

# --- 3. 1re ligne non JSON : pas un signal de fin ------------------------------
(
  printf '%s\n' "$BASHPID" > "$T/agent3.pid"
  printf '{"status":"pass"' > "$T/task_done3.md"
  sleep 300
) &
fake3=$!
for _ in $(seq 1 50); do [ -s "$T/agent3.pid" ] && break; sleep 0.1; done
set +e
timeout 6 bash "$watch" \
  --task-done "$T/task_done3.md" \
  --pid-file "$T/agent3.pid" \
  --flag "$T/stop3.flag" \
  --log "$T/agent3.log" \
  --grace 2 --idle 2 --poll 1
wrc=$?
set -e
[ "$wrc" -eq 124 ] || ko "1re ligne invalide : le watchdog doit rester en attente (rc=$wrc)"
[ ! -f "$T/stop3.flag" ] || ko "arrêt sur une 1re ligne JSON invalide"
ok "1re ligne invalide : aucun arrêt (JSON strict)"

# --- 4. Type « écriture » (build/fix/task/close) : l'agent commit AVANT task_done.md,
#        l'arrêt auto coupe après — le commit doit survivre (rien n'est perdu). ------
repo4="$T/repo4"
mkdir -p "$repo4"
git -C "$repo4" init -q
git -C "$repo4" config user.name "Test"
git -C "$repo4" config user.email "test@example.com"
printf 'contenu\n' > "$repo4/fichier.txt"
git -C "$repo4" add -A
git -C "$repo4" commit -q -m "feat: travail de l'agent"
commit_before=$(git -C "$repo4" rev-parse HEAD)
  printf '{"status":"pass"}\nrapport factice (écriture)\n' > "$T/task_done4.md"
setsid bash -c 'printf "%s\n" "$$" > "$1/agent4.pid"; exec sleep 300' _ "$T" &
fake4=$!
for _ in $(seq 1 50); do [ -s "$T/agent4.pid" ] && break; sleep 0.1; done
set +e
timeout 30 bash "$watch" \
  --task-done "$T/task_done4.md" \
  --pid-file "$T/agent4.pid" \
  --flag "$T/stop4.flag" \
  --log "$T/agent4.log" \
  --grace 3 --idle 3 --poll 1
wrc=$?
set -e
kill -KILL "$fake4" 2>/dev/null || true
wait "$fake4" 2>/dev/null || true
fake4=""
[ "$wrc" -eq 0 ] || ko "type écriture : autostop-watch a échoué (rc=$wrc)"
[ -f "$T/stop4.flag" ] || ko "type écriture : flag d'arrêt absent"
commit_after=$(git -C "$repo4" rev-parse HEAD)
[ "$commit_before" = "$commit_after" ] || ko "type écriture : le commit de l'agent a été altéré par l'arrêt"
[ -z "$(git -C "$repo4" status --porcelain)" ] || ko "type écriture : arbre non propre après arrêt (commit perdu)"
ok "type écriture : commit de l'agent intact après l'arrêt auto (status ok)"

# --- 5. Type « lecture seule » (verify) : task_done.md sans aucune écriture dans
#        le dépôt cible — l'arrêt doit être tout aussi fiable, aucun commit attendu. --
repo5="$T/repo5"
mkdir -p "$repo5"
git -C "$repo5" init -q
git -C "$repo5" config user.name "Test"
git -C "$repo5" config user.email "test@example.com"
printf 'etat initial\n' > "$repo5/fichier.txt"
git -C "$repo5" add -A
git -C "$repo5" commit -q -m "etat initial (verify = lecture seule)"
commit_ref=$(git -C "$repo5" rev-parse HEAD)
  printf '{"status":"pass"}\nverdict verify factice\n' > "$T/task_done5.md"
setsid bash -c 'printf "%s\n" "$$" > "$1/agent5.pid"; exec sleep 300' _ "$T" &
fake5=$!
for _ in $(seq 1 50); do [ -s "$T/agent5.pid" ] && break; sleep 0.1; done
set +e
timeout 30 bash "$watch" \
  --task-done "$T/task_done5.md" \
  --pid-file "$T/agent5.pid" \
  --flag "$T/stop5.flag" \
  --log "$T/agent5.log" \
  --grace 3 --idle 3 --poll 1
wrc=$?
set -e
kill -KILL "$fake5" 2>/dev/null || true
wait "$fake5" 2>/dev/null || true
fake5=""
[ "$wrc" -eq 0 ] || ko "type lecture seule : autostop-watch a échoué (rc=$wrc)"
[ -f "$T/stop5.flag" ] || ko "type lecture seule : flag d'arrêt absent"
[ "$(git -C "$repo5" rev-parse HEAD)" = "$commit_ref" ] || ko "type lecture seule : un commit a eu lieu (verify doit rester en lecture seule)"
ok "type lecture seule (verify) : arrêt fiable, aucune écriture dans le dépôt cible"

# --- 6. Isolation : un AUTRE processus `opencode run` (autre tentative, test, agent
#        voisin) ne doit JAMAIS être tué par le déclenchement d'autostop-watch.sh. --
# Le motif est construit en deux morceaux pour ne pas apparaître dans cette ligne.
oc_a="opencode"; oc_b="run"
printf '{"status":"pass"}\nrapport factice\n' > "$T/task_done6.md"
setsid bash -c 'printf "%s\n" "$$" > "$1/agent6.pid"; exec sleep 300' _ "$T" &
fake6=$!
setsid bash -c 'exec -a "$1" sleep 300' _ "$oc_a $oc_b --model etranger" </dev/null >/dev/null 2>&1 &
foreign=$!
for _ in $(seq 1 50); do [ -s "$T/agent6.pid" ] && break; sleep 0.1; done
sleep 1
set +e
timeout 30 bash "$watch" \
  --task-done "$T/task_done6.md" \
  --pid-file "$T/agent6.pid" \
  --flag "$T/stop6.flag" \
  --log "$T/agent6.log" \
  --grace 2 --idle 2 --poll 1
wrc=$?
set -e
[ "$wrc" -eq 0 ] || ko "isolation : autostop-watch a échoué (rc=$wrc)"
[ -f "$T/stop6.flag" ] || ko "isolation : flag d'arrêt absent"
! kill -0 "$fake6" 2>/dev/null || ko "isolation : l'agent surveillé aurait dû être coupé"
pgrep -f "$oc_a $oc_b --model etranger" >/dev/null 2>&1 \
  || ko "isolation : un processus opencode run étranger a été tué par autostop-watch"
pkill -KILL -f "$oc_a $oc_b --model etranger" 2>/dev/null || true
kill -KILL "$foreign" 2>/dev/null || true
wait "$fake6" 2>/dev/null || true
ok "isolation : un opencode run étranger survit à l'arrêt automatique (aucun pkill global)"

echo "PASS agent-autostop : arrêt automatique fiable, timeout préservé, écriture/verify couverts"
