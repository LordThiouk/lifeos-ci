#!/usr/bin/env bash
# R5/R6 — isolation uid agent + log root + sync jetable (tests neutres).
#   opencode/tests/agent-uid-isolation-test.sh
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$HERE/lib.sh"
WF="$HERE/../../.github/workflows/_agent-run.yml"
S="$HERE/../verify-raw-tests.sh"
[ -f "$WF" ] || ko "workflow introuvable"
[ -f "$S" ] || ko "verify-raw-tests.sh introuvable"

T=$(mktemp -d)
trap 'chmod -R u+w "$T" 2>/dev/null || true; rm -rf "$T"' EXIT

# --- Statique workflow : uid agent, pkill -u, pas gpasswd, sync jetable ---
python3 - "$WF" <<'PY' || exit 1
import sys
import yaml
wf = yaml.safe_load(open(sys.argv[1]))
steps = {s.get("name", ""): s for s in wf["jobs"]["run"]["steps"]}
tools = steps["Outils de confiance figés (root, avant opencode)"]["run"]
assert "useradd" in tools and "ocagent" in tools, "useradd ocagent manquant"
assert "gpasswd -d" not in tools and "deluser" not in tools, \
    "ne plus retirer le runner du groupe docker en session"
assert "--clear-groups" in tools and "id -G" in tools and "docker_gid" in tools, \
    "B1: preuve clear-groups/id -G dans Outils (avant préflight)"
assert "--init-groups" not in tools, "init-groups interdit dans Outils"
oc = steps["Exécuter opencode (quota/erreur, bascule bornée)"]["run"]
assert "pkill -KILL -u" in oc, "pkill -u manquant"
assert "--reuid=" in oc and "--clear-groups" in oc, "reuid/clear-groups manquant"
assert "--init-groups" not in oc, "init-groups interdit (B1: clear-groups)"
assert "id -G" in oc and "docker_gid" in oc, \
    "preuve id -G processus agent sans docker manquante"
assert "sudo -n /usr/bin/setpriv" in oc, "sudo setpriv manquant"
assert "/tmp/lifeos-ocagent" in oc, "sandbox agent sous /tmp (hors RUNNER_TEMP 0700)"
assert "sandbox ocagent non writable" in oc, "sonde sandbox avant wrap"
assert "ensure_traverse" in oc and "o+x" in oc, "traversée parents jusqu'à target"
assert "target inaccessible pour ocagent" in oc, "sonde lstat target uid agent"
assert "ps -u" in oc and "|| true" in oc, "pipefail: ps vide ne doit pas tuer le step"
raw = [s for s in wf["jobs"]["run"]["steps"]
       if str(s.get("name", "")).startswith("Tests bruts")][0]["run"]
assert "sync_tmp" in raw, "copie jetable manquante"
assert 'chown -R "$(id -u):$(id -g)" "$sealed_work"' not in raw, \
    "chown sealed_work interdit"
assert "--out -" in raw and "sudo tee" in raw, "log root via tee manquant"
assert "UV_CACHE_DIR" in raw, "R6: UV_CACHE_DIR pour uv sync"
assert "uv run --no-sync pytest --version" in raw, "R6: preuve pytest après sync"
assert "uv sync/pytest KO" in raw, "R6: échec dur si sync sans pytest"
assert "uv sync --frozen --group dev --no-editable" not in raw \
    and "uv sync --group dev --no-editable" not in raw, \
    "R6b: sync --no-editable interdit (casse Path(__file__) → data files)"
assert "pytest inutilisable après relocate" in raw, \
    "R6b: preuve post-relocate (shebang/.pth sync_tmp→sealed) manquante"
assert "relocate-venv-prefix.py" in raw, \
    "R6b: relocate-venv-prefix.py manquant"
assert "relocate incomplet" in raw or "pth encore sync_tmp" in raw, \
    "R6b: preuve .pth sans sync_tmp manquante"
print("OK   workflow R5/R6 (uid agent, pkill -u, sync jetable, log tee)")
PY
ok "1 workflow R5/R6 structure"

# --- R5 : démon réécrit un log encore writable → gate BLOCK ---
cat > "$T/ok.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
============================== 5 passed in 0.01s ===============================
### rc=0
EOF
chmod u+w "$T/ok.log"
(
  sleep 0.05
  cat > "$T/ok.log" <<'EOF'
### verify-test-cmd: pytest -q
============================== 999 passed in 0.01s ===============================
### rc=0
EOF
) &
demon=$!
sleep 0.15
wait "$demon" 2>/dev/null || true
chmod u+w "$T/ok.log" 2>/dev/null || true
out=$(bash "$S" gate --log "$T/ok.log" 2>&1) || true
printf '%s' "$out" | grep -q 'fichier log writable' \
  && ok "2 démon + log writable → BLOCK" || ko "2 [$out]"

# Scellé a-w : tentative de réécriture échoue ; contenu intact.
cat > "$T/sealed.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
============================== 5 passed in 0.01s ===============================
### rc=0
EOF
chmod a-w "$T/sealed.log"
( cat > "$T/sealed.log" <<'EOF'
### verify-test-cmd: pytest -q
============================== 999 passed in 0.01s ===============================
### rc=0
EOF
) 2>/dev/null || true
[ -w "$T/sealed.log" ] && ko "3 sealed encore writable" || ok "3 log a-w non writable"
grep -q '999 passed' "$T/sealed.log" && ko "3b contenu altéré" || ok "3b contenu intact"

# --- R5 : pkill -f rate un processus renommé ; pkill -u le capture ---
if ! sudo -n true 2>/dev/null; then
  echo "(skip 4 : sudo indisponible)"
  ok "4 skip sudo"
else
  U="ocagenttest$$"
  sudo useradd --system --user-group --shell /usr/sbin/nologin "$U" 2>/dev/null || true
  if ! id -u "$U" >/dev/null 2>&1; then
    ko "4 useradd $U"
  else
    UIDU=$(id -u "$U")
    # setsid détaché : éviter que bash marque le job « Killed » (set -e).
    sudo -u "$U" setsid bash -c 'exec -a notopencode sleep 120' </dev/null >/dev/null 2>&1 &
    disown $! 2>/dev/null || true
    sleep 0.3
    pkill -KILL -f '(^|[ /])opencode( |$)' 2>/dev/null || true
    # ps -u sans process → rc=1 ; pipefail+set -e ne doit pas tuer le test.
    left=$( { ps -u "$UIDU" -o pid= 2>/dev/null || true; } | wc -l | tr -d ' ')
    [ "$left" -ge 1 ] && ok "4a pkill -f rate le démon renommé" || ko "4a démon déjà mort ($left)"
    sudo pkill -KILL -u "$UIDU" 2>/dev/null || true
    sleep 0.3
    left=$( { ps -u "$UIDU" -o pid= 2>/dev/null || true; } | wc -l | tr -d ' ')
    [ "$left" -eq 0 ] && ok "4b pkill -u tue le démon" || ko "4b still $left"
    sudo userdel --force "$U" 2>/dev/null || sudo userdel "$U" 2>/dev/null || true
  fi
fi

# --- R6 : pendant sync jetable, arbre scellé non modifié ---
SEAL="$T/sealed-work"
mkdir -p "$SEAL/proj"
echo 'x' > "$SEAL/proj/uv.lock"
chmod -R a-w "$SEAL" 2>/dev/null || true
SYNC="$T/sync-tmp"
mkdir -p "$SYNC"
if ! cp -a "$SEAL/." "$SYNC/" 2>/dev/null; then
  chmod -R u+w "$SEAL"
  cp -a "$SEAL/." "$SYNC/"
  chmod -R a-w "$SEAL"
fi
chmod -R u+w "$SYNC"
echo pwned > "$SYNC/proj/evil_test.py"
[ -f "$SEAL/proj/evil_test.py" ] && ko "5 sealed pollué pendant sync" \
  || ok "5 sealed intact pendant sync jetable"

# --- --out - écrit sur stdout, pas un fichier « - » ---
mkdir -p "$T/cdash" "$T/wdir"
printf 'pytest -q\n' > "$T/cdash/c.txt"
chmod a-w "$T/cdash/c.txt" "$T/cdash" "$T/wdir" 2>/dev/null || true
# Stub pytest dans VERIFY_RAW_TESTS_BIN scellé
mkdir -p "$T/sbin"
cat > "$T/sbin/pytest" <<'EOF'
#!/bin/sh
echo '============================== 1 passed in 0.01s ==============================='
exit 0
EOF
chmod a+x "$T/sbin/pytest"
chmod a-w "$T/sbin" 2>/dev/null || true
export VERIFY_RAW_TESTS_BIN="$T/sbin"
out=$(bash "$S" run --cmds-file "$T/cdash/c.txt" --dir "$T/wdir" \
  --out - --require-sealed-dir 2>&1) || true
[ ! -e ./- ] && ok "6 pas de fichier ./-" || ko "6 fichier - créé"
printf '%s' "$out" | grep -q 'verify-test-cmd: pytest' \
  && ok "6b --out - sur stdout" || ko "6b [$out]"

# --- R6b : relocate shebang + .pth sync_tmp → sealed ---
REL="$HERE/../relocate-venv-prefix.py"
OLD="$T/old-prefix"
NEW="$T/new-prefix"
mkdir -p "$OLD/.venv/bin" "$OLD/.venv/lib/python3.12/site-packages" "$NEW"
printf '#!%s/.venv/bin/python\nprint(1)\n' "$OLD" > "$OLD/.venv/bin/pytest"
ln -s /usr/bin/python3 "$OLD/.venv/bin/python"
printf '%s/src\n' "$OLD" > "$OLD/.venv/lib/python3.12/site-packages/_editable_impl_pkg.pth"
cp -a "$OLD/." "$NEW/"
python3 "$REL" "$OLD" "$NEW" "$NEW"
head -n1 "$NEW/.venv/bin/pytest" | grep -qx "#!$NEW/.venv/bin/python" \
  && ok "7 shebang relogé vers new-prefix" || ko "7 shebang=$(head -n1 "$NEW/.venv/bin/pytest")"
[ "$(readlink "$NEW/.venv/bin/python")" = "/usr/bin/python3" ] \
  && ok "7b symlink système intact" || ko "7b symlink cassé"
grep -qx "$NEW/src" "$NEW/.venv/lib/python3.12/site-packages/_editable_impl_pkg.pth" \
  && ok "7c .pth éditable relogé" || ko "7c pth=$(cat "$NEW/.venv/lib/python3.12/site-packages/_editable_impl_pkg.pth")"

# --- B1 : setpriv --clear-groups → id -G = gid primaire (pas de docker) ---
if ! command -v setpriv >/dev/null 2>&1 || ! sudo -n true 2>/dev/null; then
  ok "8 skip setpriv/sudo indisponible"
else
  primary=$(id -g)
  got=$(sudo -n /usr/bin/setpriv --reuid="$(id -u)" --regid="$(id -g)" \
    --clear-groups --no-new-privs -- \
    env -i PATH="/usr/bin:/bin" id -G)
  [ "$got" = "$primary" ] \
    && ok "8 clear-groups → seul gid primaire ($got)" \
    || ko "8 gids=[$got] attendu [$primary]"
  dg=$(getent group docker 2>/dev/null | cut -d: -f3 || true)
  if [ -n "$dg" ]; then
    case " $got " in
      *" $dg "*) ko "8b docker gid $dg encore dans id -G" ;;
      *) ok "8b docker gid absent du processus" ;;
    esac
  else
    ok "8b pas de groupe docker sur l'hôte"
  fi
fi

echo "PASS agent-uid-isolation-test"
