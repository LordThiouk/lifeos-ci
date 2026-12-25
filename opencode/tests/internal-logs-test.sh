#!/usr/bin/env bash
# Journaux internes opencode : collecte + masquage + archivage + push fullrun-logs et
# branchement dans _agent-run.yml pour tous les agents/tentatives.
#   opencode/tests/internal-logs-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

script="$here/internal-logs.sh"
[ -x "$script" ] || ko "internal-logs.sh manquant ou non exécutable"
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0

# --- 1. collecte : seuls les journaux de la tentative, masqués, résumé synthétique ---
mkdir -p "$T/internals" "$T/out"
marker="$T/attempt.start"
touch -d '2025-01-01T00:00:00Z' "$marker"
canary1="ghp_$(rand_alnum 32)"
canary2="sk-$(rand_alnum 24)"
printf 'old token=%s ERROR should not be collected\n' "$canary1" > "$T/internals/old.log"
touch -d '2024-01-01T00:00:00Z' "$T/internals/old.log"
cat > "$T/internals/current.log" <<EOF
2026-12-22T10:00:00Z INFO start token=$canary1
2026-12-22T10:00:01Z WARN retry status=429
2026-12-22T10:00:02Z ERROR provider failed token=$canary2
2026-12-22T10:00:03Z DEBUG timeout after 120000ms
EOF
touch "$T/internals/current.log"
rc=0
out=$(OC_ISA_KEY_FILE=/dev/null bash "$script" collect \
  --dir "$T/internals" --since "$marker" --out "$T/out" --label "01-opencode/model" \
  --redact "$here/redact-log.sh" --key-file /dev/null --reason silence --print 2>&1) || rc=$?
[ "$rc" -eq 0 ] || { echo "FAIL 1 collect rc=$rc : $out"; fail=1; }
dest="$T/out/01-opencode_model"
[ -d "$dest" ] || { echo "FAIL 1 dossier par tentative absent : $dest"; fail=1; }
[ -s "$dest/summary.log" ] || { echo "FAIL 1 résumé absent"; fail=1; }
find "$dest" -name '*.log' ! -name 'summary.log' | grep -q . || { echo "FAIL 1 journal interne non archivé"; fail=1; }
if find "$dest" -type f -exec grep -lF "$canary1" {} + 2>/dev/null | grep -q . \
   || find "$dest" -type f -exec grep -lF "$canary2" {} + 2>/dev/null | grep -q .; then
  echo "FAIL 1 canari non masqué dans l'archive"; fail=1
fi
grep -qF '[REDACTED:github-token]' "$dest/summary.log" || { echo "FAIL 1 motif github masqué absent"; fail=1; }
grep -qF '[REDACTED:sk-key]' "$dest/summary.log" || { echo "FAIL 1 motif sk masqué absent"; fail=1; }
grep -qi 'WARN' "$dest/summary.log" || { echo "FAIL 1 extrait WARN absent"; fail=1; }
grep -qi 'ERROR' "$dest/summary.log" || { echo "FAIL 1 extrait ERROR absent"; fail=1; }
grep -qi 'timeout' "$dest/summary.log" || { echo "FAIL 1 extrait timeout absent"; fail=1; }
if find "$dest" -type f -exec grep -lF 'old token=' {} + 2>/dev/null | grep -q .; then
  echo "FAIL 1 fichier antérieur au marqueur collecté"; fail=1
fi
printf '%s' "$out" | grep -qF "$canary1" && { echo "FAIL 1 canari affiché"; fail=1; }
printf '%s' "$out" | grep -qF "$canary2" && { echo "FAIL 1 canari affiché"; fail=1; }
[ "$fail" -eq 0 ] && ok "collecte + masquage + résumé par tentative (fichier antérieur exclu)"

# --- 2. dossier absent = pas d'erreur, résumé explicite sans secret ---
rc=0
OC_ISA_KEY_FILE=/dev/null bash "$script" collect \
  --dir "$T/absent" --since "$marker" --out "$T/out2" --label "01-vide" \
  --redact "$here/redact-log.sh" --key-file /dev/null >/dev/null 2>&1 || rc=$?
[ "$rc" -eq 0 ] || { echo "FAIL 2 collect dossier absent rc=$rc"; fail=1; }
[ -s "$T/out2/01-vide/summary.log" ] || { echo "FAIL 2 résumé vide absent"; fail=1; }
ok "dossier de journaux internes absent toléré"

# --- 3. push vers une branche fullrun-logs/* (dépôt nu local) ---
git init -q --bare "$T/remote.git"
rc=0
out=$(bash "$script" push --archive "$T/out" --repo target --job job1 --run 42 \
  --remote "$T/remote.git" --gitleaks /bin/true 2>&1) || rc=$?
[ "$rc" -eq 0 ] || { echo "FAIL 3 push rc=$rc : $out"; fail=1; }
# Régression : le trap EXIT ne doit pas lire une variable locale disparue.
case "$out" in *"unbound variable"*) echo "FAIL 3 trap EXIT : variable non définie : $out"; fail=1 ;; esac
br="fullrun-logs/job1-42-internal"
git --git-dir="$T/remote.git" rev-parse -q --verify "refs/heads/$br" >/dev/null \
  || { echo "FAIL 3 branche $br absente"; fail=1; }
tree=$(git --git-dir="$T/remote.git" ls-tree -r --name-only "$br")
printf '%s\n' "$tree" | grep -q '^\.fullrun/logs/job1-42/internal/01-opencode_model/summary\.log$' \
  || { echo "FAIL 3 chemin d'archive inattendu : $tree"; fail=1; }
if printf '%s\n' "$tree" | grep -q 'old\.log'; then
  echo "FAIL 3 journal antérieur poussé"; fail=1
fi
if git --git-dir="$T/remote.git" grep -F "$canary1" "$br" >/dev/null 2>&1 \
   || git --git-dir="$T/remote.git" grep -F "$canary2" "$br" >/dev/null 2>&1; then
  echo "FAIL 3 canari présent dans la branche poussée"; fail=1
fi
ok "push des journaux internes masqués sur fullrun-logs/*"

# --- 4. refus si le contrôle anti-secrets échoue ou branche interdite ---
mkdir -p "$T/bad"
printf 'raw %s\n' "$canary1" > "$T/bad/leak.log"
printf '#!/usr/bin/env bash\nexit 1\n' > "$T/fakegl"; chmod +x "$T/fakegl"
git init -q --bare "$T/remote2.git"
rc=0
bash "$script" push --archive "$T/bad" --repo target --job job2 --run 43 \
  --remote "$T/remote2.git" --gitleaks "$T/fakegl" >/dev/null 2>&1 || rc=$?
[ "$rc" -ne 0 ] || { echo "FAIL 4 push accepté malgré secret"; fail=1; }
git --git-dir="$T/remote2.git" rev-parse -q --verify "refs/heads/fullrun-logs/job2-43-internal" >/dev/null 2>&1 \
  && { echo "FAIL 4 branche créée malgré refus gitleaks"; fail=1; }
rc=0
bash "$script" push --archive "$T/out" --repo target --job job3 --run 44 \
  --remote "$T/remote2.git" --branch main --gitleaks /bin/true >/dev/null 2>&1 || rc=$?
[ "$rc" -ne 0 ] || { echo "FAIL 4 branche main acceptée"; fail=1; }
ok "refus gitleaks et branche hors fullrun-logs/*"

# --- 5. branchement _agent-run.yml : tous agents, collecte à chaque fin de tentative ---
wf="$here/../.github/workflows/_agent-run.yml"
[ -f "$wf" ] || { echo "FAIL 5 workflow introuvable"; exit 1; }
python3 - "$wf" <<'PY' || exit 1
import sys, yaml
y = yaml.safe_load(open(sys.argv[1]))
steps = y["jobs"]["run"]["steps"]
def step(name):
    for s in steps:
        if name in s.get("name", ""):
            return s
    raise AssertionError("step introuvable : " + name)

oc = step("Exécuter opencode")["run"]
for needle in (
    "--log-level DEBUG",
    'logdir="$agent_home/.local/share/opencode/log"',
    'mkdir -p "$logdir" "$agent_tmp/internal-logs"',
    'internal-logs.sh" collect',
    '--since "$marker"',
    '--reason "$collect_reason"',
    'show_internal "$attempt_label" "silence"',
    'show_internal "$attempt_label" "quota"',
    'show_internal "$attempt_label" "erreur"',
    'show_internal "$attempt_label" "timeout"',
    'STATE_DIR/internal-logs',
):
    assert needle in oc, "branchage interne incomplet : %r absent" % needle
# Collecte avant tous les continue/break de fin de tentative (silence/quota/rc).
i_collect = oc.index('internal-logs.sh" collect')
assert i_collect < oc.index('show_internal "$attempt_label" "silence"')
assert i_collect < oc.index('show_internal "$attempt_label" "quota"')
assert i_collect < oc.index('show_internal "$attempt_label" "timeout"')

freeze = step("Outils de confiance figés")["run"]
for tool in ("internal-logs.sh", "role-guard.sh"):
    assert tool in freeze, "outil non figé : " + tool

push = step("Porte gitleaks, garde-fou, push")["run"]
assert 'role-guard.sh" worktree' in push, "garde-fou de rôle absent du push"
arch = step("Archiver le run")
assert arch.get("if") == "always()" or "always()" in str(arch.get("if")), "archive sautée en cas d'échec"
assert not arch.get("continue-on-error"), "une archive perdue doit rougir le run"
for needle in ("archive-private.sh", "internal-logs", "RUN_ID", '--private "${TARGET_PRIVATE:-false}"'):
    assert needle in arch["run"], "archive privée incomplète : %r absent" % needle
script = open(sys.argv[1].replace(".github/workflows/_agent-run.yml", "opencode/archive-private.sh")).read()
for needle in ('internal-logs.sh" push', "--token-stdin", '"$gl" dir --no-banner --redact --exit-code 42', "-internal"):
    assert needle in script, "push des journaux internes incomplet : %r absent" % needle
# Le dernier passage de gitleaks suit le masquage et le manifeste, et précède l'envoi.
assert script.index("mask-findings.py\"") < script.index('} > "$arc/MANIFESTE.txt"') \
    < script.rindex("scan; rc=$?") < script.index('internal-logs.sh" push'), "archive sans contrôle final"
print("OK   _agent-run.yml : capture/masquage/archive/push branchés pour tous les agents")
PY

[ "$fail" -eq 0 ] || exit 1
echo "PASS internal-logs : tests journaux internes opencode"
