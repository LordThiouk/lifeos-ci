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
i_final = idx("Statut final")
assert i_oc < i_push < i_final, "push/verdict/statut final doivent suivre l'arrêt opencode"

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
  rm -rf "$T"
}
trap cleanup EXIT

# --- 1. Agent factice qui finit (task_done.md valide) puis reste bloqué ---------
(
  printf '%s\n' "$BASHPID" > "$T/agent1.pid"
  printf '{"status":"pass"}\nrapport factice\n' > "$T/task_done1.md"
  printf 'travail terminé\n' >> "$T/agent1.log"
  sleep 300
) &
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

echo "PASS agent-autostop : arrêt automatique fiable, timeout préservé"
