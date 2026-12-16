#!/usr/bin/env bash
# Tests de opencode/verify-raw-tests.sh : liste blanche, cmds-file scellé,
# PATH sans dirs writable, exécution env minimal, porte et empreinte vide.
# Fixtures neutres uniquement (pkg/, tools/sub/, tests/unit/).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../verify-raw-tests.sh"
T=$(mktemp -d)
cleanup() {
  # Remettre les bits d'écriture avant rm (fichiers/dirs scellés 0444/0555).
  chmod -R u+w "$T" 2>/dev/null || true
  rm -rf "$T"
}
trap cleanup EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# Bin scellé (non writable) pour les stubs — jamais ~/.local/bin.
mkdir -p "$T/repo" "$T/sealed-bin" "$T/fakehome/.local/bin" "$T/writable-bin"
install_stubs() {
  cat > "$T/sealed-bin/pytest" <<'EOF'
#!/bin/sh
echo "============================= test session starts =============================="
echo "============================== 5 passed in 0.01s ==============================="
exit 0
EOF
  cat > "$T/sealed-bin/uv" <<'EOF'
#!/bin/sh
while [ $# -gt 0 ]; do
  case "$1" in
    run) shift ;;
    --directory) shift; shift ;;
    pytest) shift; exec pytest "$@" ;;
    *) shift ;;
  esac
done
exit 1
EOF
  chmod 0755 "$T/sealed-bin/pytest" "$T/sealed-bin/uv"
  chmod 0555 "$T/sealed-bin"
}
install_stubs
export HOME="$T/fakehome"
export VERIFY_RAW_TESTS_BIN="$T/sealed-bin"
# PATH hôte hors run : peu importe l'ordre ; run reconstruit un PATH sûr.
export PATH="$T/writable-bin:$T/fakehome/.local/bin:/usr/bin:/bin"

# Sceller un cmds-file (fichier + parent non writable par l'uid courant).
seal_cmds() {
  local content=$1 dest=$2
  local d
  d=$(dirname -- "$dest")
  mkdir -p "$d"
  # Remettre le parent writable le temps d'écrire.
  chmod u+w "$d" 2>/dev/null || true
  printf '%s' "$content" > "$dest"
  chmod 0444 "$dest"
  chmod 0555 "$d"
}

# --- 0. validate-cmd : légitimes vs injection / options dangereuses ---
out=$(bash "$S" validate-cmd 'uv run --directory pkg pytest tests/unit/a.py'); rc=$?
eq "$rc" "0" "0a uv run --directory pkg pytest -> PASS"
out=$(bash "$S" validate-cmd 'uv run --directory tools/sub pytest tests/unit/b.py'); rc=$?
eq "$rc" "0" "0b tools/sub pytest -> PASS"
out=$(bash "$S" validate-cmd 'flutter test'); rc=$?
eq "$rc" "0" "0c flutter test -> PASS"
out=$(bash "$S" validate-cmd 'pytest; echo pwned'); rc=$?
eq "$rc" "1" "0d ; injection -> refus"
printf '%s' "$out" | grep -q 'BLOCK' && ok "0e ; message BLOCK" || ko "0e [$out]"
out=$(bash "$S" validate-cmd 'pytest && true'); rc=$?
eq "$rc" "1" "0f && injection -> refus"
out=$(bash "$S" validate-cmd 'pytest | cat'); rc=$?
eq "$rc" "1" "0g pipe -> refus"
out=$(bash "$S" validate-cmd 'pytest ${IFS}'); rc=$?
eq "$rc" "1" "0h \${IFS} -> refus"
out=$(bash "$S" validate-cmd 'echo bonjour'); rc=$?
eq "$rc" "1" "0i echo hors liste blanche -> refus"
out=$(bash "$S" validate-cmd 'pytest "unbalanced'); rc=$?
eq "$rc" "1" "0j guillemet non équilibré -> refus"
out=$(bash "$S" validate-cmd 'pytest /tmp/x.py'); rc=$?
eq "$rc" "1" "0k chemin absolu -> refus"
out=$(bash "$S" validate-cmd 'pytest ../evil.py'); rc=$?
eq "$rc" "1" "0l .. traversal -> refus"
out=$(bash "$S" validate-cmd 'pytest -p evilplugin'); rc=$?
eq "$rc" "1" "0m pytest -p -> refus"
out=$(bash "$S" validate-cmd 'pytest -c /tmp/pytest.ini'); rc=$?
eq "$rc" "1" "0n pytest -c -> refus"
out=$(bash "$S" validate-cmd 'pytest --override-ini x=y'); rc=$?
eq "$rc" "1" "0o --override-ini -> refus"
out=$(bash "$S" validate-cmd 'pytest --basetemp /tmp/t'); rc=$?
eq "$rc" "1" "0p --basetemp -> refus"
out=$(bash "$S" validate-cmd 'go test -exec evil'); rc=$?
eq "$rc" "1" "0q go -exec -> refus"
out=$(bash "$S" validate-cmd 'cargo test --config evil.toml'); rc=$?
eq "$rc" "1" "0r cargo --config -> refus"
out=$(bash "$S" validate-cmd 'bun test --preload evil.js'); rc=$?
eq "$rc" "1" "0s bun --preload -> refus"
out=$(bash "$S" validate-cmd 'npm test --prefix /tmp'); rc=$?
eq "$rc" "1" "0t npm --prefix -> refus"
out=$(bash "$S" validate-cmd 'uv run --directory /etc pytest tests/a.py'); rc=$?
eq "$rc" "1" "0u --directory absolu -> refus"
out=$(bash "$S" validate-cmd 'go test ./...'); rc=$?
eq "$rc" "0" "0v go test ./... -> PASS"
out=$(bash "$S" validate-cmd 'pytest -pevil'); rc=$?
eq "$rc" "1" "0w pytest -p collé -> refus"
out=$(bash "$S" validate-cmd 'pytest --config-file evil.ini'); rc=$?
eq "$rc" "1" "0x --config-file -> refus"
out=$(bash "$S" validate-cmd 'pytest -o x=y'); rc=$?
eq "$rc" "1" "0y pytest -o -> refus"
out=$(bash "$S" validate-cmd 'pytest --confcutdir evil'); rc=$?
eq "$rc" "1" "0z --confcutdir -> refus"
out=$(bash "$S" validate-cmd 'go test -toolexec evil'); rc=$?
eq "$rc" "1" "0aa go -toolexec -> refus"
out=$(bash "$S" validate-cmd 'bun test -r evil.js'); rc=$?
eq "$rc" "1" "0ab bun -r -> refus"
out=$(bash "$S" validate-cmd 'bun test --require evil.js'); rc=$?
eq "$rc" "1" "0ac bun --require -> refus"
out=$(bash "$S" validate-cmd 'npm test --script-shell /bin/sh'); rc=$?
eq "$rc" "1" "0ad npm --script-shell -> refus"
out=$(bash "$S" validate-cmd 'npm test --userconfig /tmp/npmrc'); rc=$?
eq "$rc" "1" "0ae npm --userconfig -> refus"
out=$(bash "$S" validate-cmd 'yarn test --cwd /tmp'); rc=$?
eq "$rc" "1" "0af yarn --cwd -> refus"
out=$(bash "$S" validate-cmd 'pnpm test --dir /tmp'); rc=$?
eq "$rc" "1" "0ag pnpm --dir -> refus"
out=$(bash "$S" validate-cmd 'pnpm test -C /tmp'); rc=$?
eq "$rc" "1" "0ah pnpm -C -> refus"
out=$(bash "$S" validate-cmd 'npm test --node-options=--require=x'); rc=$?
eq "$rc" "1" "0ai npm --node-options -> refus"
out=$(bash "$S" validate-cmd 'npm test --globalconfig /tmp/npmrc'); rc=$?
eq "$rc" "1" "0aj npm --globalconfig -> refus"
out=$(bash "$S" validate-cmd 'yarn test --rcfile /tmp/yarnrc'); rc=$?
eq "$rc" "1" "0ak yarn --rcfile -> refus"
out=$(bash "$S" validate-cmd 'go test -modfile evil.mod'); rc=$?
eq "$rc" "1" "0al go -modfile -> refus"
out=$(bash "$S" validate-cmd 'go test -C /tmp'); rc=$?
eq "$rc" "1" "0am go -C -> refus"
out=$(bash "$S" validate-cmd 'cargo test --manifest-path evil/Cargo.toml'); rc=$?
eq "$rc" "1" "0an cargo --manifest-path -> refus"
out=$(bash "$S" validate-cmd 'pytest --pyargs evil'); rc=$?
eq "$rc" "1" "0ao pytest --pyargs -> refus"
out=$(bash "$S" validate-cmd 'pytest --inifile evil.ini'); rc=$?
eq "$rc" "1" "0ap pytest --inifile -> refus"

# --- 1. extract-cmds : diagnostic legacy (run n'utilise plus le prompt) ---
printf '# prompt\nrien à faire\ntexte verify-test-cmd: ignoré\n' > "$T/p0"
out=$(bash "$S" extract-cmds --prompt "$T/p0"); rc=$?
eq "$rc" "0" "1a 0 commande -> code 0"
eq "$out" "" "1b 0 commande -> sortie vide"

printf 'intro\nverify-test-cmd: echo un\nfin\n' > "$T/p1"
out=$(bash "$S" extract-cmds --prompt "$T/p1"); rc=$?
eq "$rc" "0" "1c 1 commande -> code 0"
eq "$out" "echo un" "1d 1 commande extraite"

printf '  verify-test-cmd: echo un\nverify-test-cmd: echo deux\n' > "$T/p2"
out=$(bash "$S" extract-cmds --prompt "$T/p2"); rc=$?
eq "$rc" "0" "1e 2 commandes -> code 0"
eq "$out" "$(printf 'echo un\necho deux')" "1f 2 commandes extraites (espaces de tête tolérés)"

# --- 2. run : --cmds-file scellé ; --prompt interdit ; PATH sûr ---
seal_cmds $'pytest\n' "$T/sealed-cmds/green.txt"
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/green.txt" --dir "$T/repo" --out "$T/green.log"); rc=$?
eq "$rc" "0" "2a commande verte -> code 0"
grep -q '^### verify-test-cmd: pytest$' "$T/green.log" && ok "2b en-tête dans --out" || ko "2b en-tête absent"
grep -q '^### rc=0$' "$T/green.log" && ok "2c rc=0 dans --out" || ko "2c rc=0 absent"
printf '%s' "$out" | grep -q '5 passed' && ok "2d sortie sur stdout" || ko "2d sortie stdout absente [$out]"
grep -q '5 passed' "$T/green.log" && ok "2e sortie dans --out" || ko "2e sortie --out absente"

seal_cmds $'pytest; exit 7\n' "$T/sealed-cmds/red.txt"
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/red.txt" --dir "$T/repo" --out "$T/red.log" 2>&1); rc=$?
eq "$rc" "1" "2f injection ; -> code 1"
grep -q 'BLOCK commande de test refusée' "$T/red.log" && ok "2g refus liste blanche dans --out" || ko "2g"
grep -q '^### rc=1$' "$T/red.log" && ok "2h ### rc=1 dans --out" || ko "2h"
! grep -q 'pwned' "$T/red.log" && ok "2h2 pas d'exécution post-;" || ko "2h2 fuite exécution"

# Env minimal : stub scellé qui affiche une var
chmod u+w "$T/sealed-bin"
cat > "$T/sealed-bin/pytest" <<'EOF'
#!/bin/sh
printf '%s\n' "${CI_TOKEN:-absent}"
echo "============================= test session starts =============================="
echo "============================== 1 passed in 0.01s ==============================="
exit 0
EOF
chmod 0755 "$T/sealed-bin/pytest"
chmod 0555 "$T/sealed-bin"
seal_cmds $'pytest\n' "$T/sealed-cmds/env.txt"
CI_TOKEN=secret-test bash "$S" run --cmds-file "$T/sealed-cmds/env.txt" --dir "$T/repo" --out "$T/env.log" >/dev/null
grep -q 'absent' "$T/env.log" && ok "2i environnement minimal sans secret" || ko "2i environnement non minimal"
install_stubs

seal_cmds '' "$T/sealed-cmds/none.txt"
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/none.txt" --dir "$T/repo" --out "$T/none.log"); rc=$?
eq "$rc" "0" "2j aucune commande -> code 0"
grep -q '^### aucune commande déclarée$' "$T/none.log" && ok "2k marqueur aucune commande" || ko "2k marqueur absent"

out=$(bash "$S" run --prompt "$T/p1" --dir "$T/repo" --out "$T/forbid.log" 2>&1); rc=$?
[ "$rc" -ne 0 ] && ok "2l --prompt interdit (rc!=0)" || ko "2l --prompt encore accepté"
printf '%s' "$out" | grep -qi 'cmds-file\|interdit\|prompt' && ok "2m message --prompt" || ko "2m [$out]"

seal_cmds '' "$T/sealed-cmds/empty2.txt"
bash "$S" run --cmds-file "$T/sealed-cmds/empty2.txt" --dir "$T/repo" --out "$T/no-inject.log" >/dev/null
grep -q 'aucune commande déclarée' "$T/no-inject.log" && ok "2n cmds-file vide ignore prompt" || ko "2n"
! grep -q 'INJECT' "$T/no-inject.log" && ok "2o pas d'INJECT" || ko "2o fuite"

# 2p : cmds légitimes neutres — indépendant de l'ordre du PATH hôte
# (faux lanceur en tête de PATH hôte + stubs uniquement dans sealed-bin).
cat > "$T/writable-bin/pytest" <<'EOF'
#!/bin/sh
echo FAKE_WIN
exit 0
EOF
cat > "$T/fakehome/.local/bin/pytest" <<'EOF'
#!/bin/sh
echo FAKE_HOME
exit 0
EOF
chmod +x "$T/writable-bin/pytest" "$T/fakehome/.local/bin/pytest"
install_stubs
seal_cmds "$(printf '%s\n' \
  'uv run --directory pkg pytest tests/unit/a.py' \
  'uv run --directory tools/sub pytest tests/unit/b.py')" \
  "$T/sealed-cmds/legit.txt"
# PATH hôte hostile : writable d'abord — run doit ignorer.
export PATH="$T/writable-bin:$T/fakehome/.local/bin:/usr/bin:/bin"
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/legit.txt" --dir "$T/repo" --out "$T/legit.log"); rc=$?
eq "$rc" "0" "2p cmds légitimes pkg+tools/sub -> code 0"
grep -c '^### verify-test-cmd:' "$T/legit.log" | grep -qx 2 && ok "2q 2 cmds exécutées" || ko "2q"
grep -q 'tools/sub' "$T/legit.log" && ok "2r tools/sub dans log" || ko "2r"
! grep -q 'FAKE_WIN\|FAKE_HOME' "$T/legit.log" && ok "2s faux lanceur PATH ignoré" || ko "2s fuite faux lanceur"

# 2t : réécriture cmds-file (parent writable) + faux lanceur => BLOCK
mkdir -p "$T/attack-cmds"
chmod 0755 "$T/attack-cmds"
printf 'pytest\n' > "$T/attack-cmds/cmds.txt"
chmod 0644 "$T/attack-cmds/cmds.txt"
# Simule rm+recreate par l'agent
rm -f "$T/attack-cmds/cmds.txt"
printf 'pytest\n' > "$T/attack-cmds/cmds.txt"
out=$(bash "$S" run --cmds-file "$T/attack-cmds/cmds.txt" --dir "$T/repo" --out "$T/attack.log" 2>&1); rc=$?
eq "$rc" "1" "2t cmds-file writable -> code 1"
grep -q 'BLOCK cmds-file modifiable' "$T/attack.log" && ok "2u BLOCK cmds-file modifiable" || ko "2u [$out]"
! grep -q 'FAKE_WIN\|5 passed' "$T/attack.log" && ok "2v pas d'exec sur cmds writable" || ko "2v"

# 2w : working tree agent modifié + --check-repo => BLOCK (N3)
mkdir -p "$T/agent-repo/pkg/tests/unit" "$T/sealed-work/pkg/tests/unit"
printf 'ok\n' > "$T/agent-repo/pkg/tests/unit/a.py"
printf 'ok\n' > "$T/sealed-work/pkg/tests/unit/a.py"
git -C "$T/agent-repo" init -q
git -C "$T/agent-repo" config user.email t@t.t
git -C "$T/agent-repo" config user.name t
git -C "$T/agent-repo" add -A && git -C "$T/agent-repo" commit -qm base
base_sha=$(git -C "$T/agent-repo" rev-parse HEAD)
# Attaque : vider le test dans la copie agent
printf '' > "$T/agent-repo/pkg/tests/unit/a.py"
chmod 0555 "$T/sealed-work" 2>/dev/null || chmod a-w "$T/sealed-work"
seal_cmds $'pytest\n' "$T/sealed-cmds/n3.txt"
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/n3.txt" \
  --dir "$T/sealed-work" --check-repo "$T/agent-repo" --expect-head "$base_sha" \
  --require-sealed-dir --out "$T/n3-dirty.log" 2>&1); rc=$?
eq "$rc" "1" "2w working tree dirty -> code 1"
grep -q 'BLOCK working tree' "$T/n3-dirty.log" && ok "2x BLOCK working tree" || ko "2x [$out]"
! grep -q '5 passed' "$T/n3-dirty.log" && ok "2y pas d'exec si dirty" || ko "2y"

# 2z : HEAD a bougé => BLOCK
git -C "$T/agent-repo" checkout -q -- pkg/tests/unit/a.py
printf 'other\n' > "$T/agent-repo/pkg/tests/unit/b.py"
git -C "$T/agent-repo" add -A && git -C "$T/agent-repo" commit -qm moved
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/n3.txt" \
  --dir "$T/sealed-work" --check-repo "$T/agent-repo" --expect-head "$base_sha" \
  --require-sealed-dir --out "$T/n3-head.log" 2>&1); rc=$?
eq "$rc" "1" "2z HEAD bougé -> code 1"
grep -q 'BLOCK HEAD a bougé' "$T/n3-head.log" && ok "2aa BLOCK HEAD" || ko "2aa [$out]"

# 2ab : arbre --dir writable + --require-sealed-dir => BLOCK
git -C "$T/agent-repo" reset -q --hard "$base_sha"
mkdir -p "$T/writable-work"
chmod 0755 "$T/writable-work"
out=$(bash "$S" run --cmds-file "$T/sealed-cmds/n3.txt" \
  --dir "$T/writable-work" --check-repo "$T/agent-repo" --expect-head "$base_sha" \
  --require-sealed-dir --out "$T/n3-wdir.log" 2>&1); rc=$?
eq "$rc" "1" "2ab dir writable -> code 1"
grep -q 'BLOCK arbre de tests writable' "$T/n3-wdir.log" && ok "2ac BLOCK dir writable" || ko "2ac [$out]"

# --- 3. gate : signatures de succès / échec ---
# N5 : gate exige log non writable — sceller avant chaque appel.
do_gate() { chmod a-w "$1" 2>/dev/null || true; bash "$S" gate --log "$1"; }

cat > "$T/pytest-ok.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
platform linux -- Python
collected 5 items
tests/test_a.py .....
============================== 5 passed in 0.01s ===============================
### rc=0
EOF
out=$(do_gate "$T/pytest-ok.log"); rc=$?
eq "$rc" "0" "3a pytest vert (5 passed) -> code 0"
eq "$out" "PASS" "3b pytest vert -> PASS"

printf '### verify-test-cmd: pytest\n============================== 1 passed in 0.01s ===============================\n### rc=0\n' > "$T/no-session.log"
out=$(do_gate "$T/no-session.log"); rc=$?
eq "$rc" "1" "3c passed sans session -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3d passed sans session -> BLOCK" || ko "3d [$out]"

cat > "$T/failed.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
============================== 1 passed, 1 failed in 0.01s ===============================
### rc=0
EOF
out=$(do_gate "$T/failed.log"); rc=$?
eq "$rc" "1" "3e 1 failed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3f 1 failed -> BLOCK" || ko "3f [$out]"

: > "$T/empty.log"
out=$(do_gate "$T/empty.log"); rc=$?
eq "$rc" "1" "3g log vide -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3h log vide -> BLOCK" || ko "3h [$out]"

cat > "$T/rc2.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
============================== 1 passed in 0.01s ===============================
### rc=2
EOF
out=$(do_gate "$T/rc2.log"); rc=$?
eq "$rc" "1" "3i ### rc=2 -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3j ### rc=2 -> BLOCK" || ko "3j [$out]"

printf '### verify-test-cmd: flutter test\n00:01 +1: All tests passed!\n### rc=0\n' > "$T/flutter.log"
out=$(do_gate "$T/flutter.log"); rc=$?
eq "$rc" "0" "3k flutter vert -> code 0"
eq "$out" "PASS" "3l flutter vert -> PASS"

printf '### verify-test-cmd: flutter test\n00:01 +0: All tests passed!\n### rc=0\n' > "$T/flutter-zero.log"
out=$(do_gate "$T/flutter-zero.log"); rc=$?
eq "$rc" "1" "3k2 flutter +0 All tests passed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3k3 flutter +0 -> BLOCK" || ko "3k3 [$out]"

cat > "$T/flutter-progress.log" <<'EOF'
### verify-test-cmd: flutter test
00:00 +0: loading /tmp/app/test/widget_test.dart
00:01 +1: All tests passed!
### rc=0
EOF
out=$(do_gate "$T/flutter-progress.log"); rc=$?
eq "$rc" "0" "3k4 flutter progression +0 puis +1 -> code 0"
eq "$out" "PASS" "3k5 flutter progression -> PASS"

cat > "$T/fake-opencode.log" <<'EOF'
# journal opencode (prompt + texte modèle) — PAS une sortie de commande
Je vais lancer les tests.
============================= test session starts ==============================
============================== 212 passed in 1.23s ===============================
Tous les tests passent.
EOF
out=$(do_gate "$T/fake-opencode.log"); rc=$?
eq "$rc" "1" "3m log opencode faux 212 passed sans cmd -> code 1"
printf '%s' "$out" | grep -q 'aucune commande de test déclarée' \
  && ok "3n log opencode sans cmd -> BLOCK (ignore 212 passed)" \
  || ko "3n [$out]"

# N5 : log encore writable → BLOCK (réécriture démon)
cp "$T/pytest-ok.log" "$T/writable-ok.log" 2>/dev/null \
  || cat "$T/pytest-ok.log" > "$T/writable-ok.log"
chmod u+w "$T/writable-ok.log"
# Recreate content (pytest-ok may be a-w)
cat > "$T/writable-ok.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
============================== 5 passed in 0.01s ===============================
### rc=0
EOF
chmod u+w "$T/writable-ok.log"
out=$(bash "$S" gate --log "$T/writable-ok.log" 2>&1); rc=$?
eq "$rc" "1" "3n5 writable log -> code 1"
printf '%s' "$out" | grep -q 'fichier log writable' \
  && ok "3n6 BLOCK log writable" || ko "3n6 [$out]"

printf '### aucune commande déclarée\n' > "$T/none.log"
out=$(do_gate "$T/none.log"); rc=$?
eq "$rc" "1" "3o marqueur aucune commande -> code 1"
printf '%s' "$out" | grep -q 'aucune commande de test déclarée' \
  && ok "3p marqueur aucune commande -> BLOCK" || ko "3p [$out]"

cat > "$T/zero-passed.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
collected 0 items
============================== 0 passed in 0.01s ===============================
### rc=0
EOF
out=$(do_gate "$T/zero-passed.log"); rc=$?
eq "$rc" "1" "3q 0 passed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3r 0 passed -> BLOCK" || ko "3r [$out]"

cat > "$T/zero-pass-dot.log" <<'EOF'
### verify-test-cmd: bun test
bun test
0 pass. 0 fail.
### rc=0
EOF
out=$(do_gate "$T/zero-pass-dot.log"); rc=$?
eq "$rc" "1" "3s 0 pass. -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3t 0 pass. -> BLOCK" || ko "3t [$out]"

cat > "$T/tests-zero.log" <<'EOF'
### verify-test-cmd: npm test
============================= test session starts ==============================
Tests: 0 passed, 0 failed
### rc=0
EOF
out=$(do_gate "$T/tests-zero.log"); rc=$?
eq "$rc" "1" "3u Tests: 0 passed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3v Tests: 0 passed -> BLOCK" || ko "3v [$out]"

cat > "$T/no-tests-ran.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
no tests ran
### rc=0
EOF
out=$(do_gate "$T/no-tests-ran.log"); rc=$?
eq "$rc" "1" "3w no tests ran -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3x no tests ran -> BLOCK" || ko "3x [$out]"

# Recréer pytest-ok (peut être a-w après do_gate).
cat > "$T/pytest-ok2.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
platform linux -- Python
collected 5 items
tests/test_a.py .....
============================== 5 passed in 0.01s ===============================
### rc=0
EOF
out=$(do_gate "$T/pytest-ok2.log"); rc=$?
eq "$rc" "0" "3y vrai 5 passed issu de la cmd -> code 0"
eq "$out" "PASS" "3z vrai 5 passed issu de la cmd -> PASS"

# Hotfix : « .*([0-9]+) passed » glouton capturait « 0 » dans « 210 passed ».
cat > "$T/two-ten-passed.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
collected 210 items
============================== 210 passed in 1.23s ===============================
### rc=0
EOF
out=$(do_gate "$T/two-ten-passed.log"); rc=$?
eq "$rc" "0" "3z2 210 passed -> code 0 (pas capture gloutonne du 0)"
eq "$out" "PASS" "3z3 210 passed -> PASS"

cat > "$T/wl-block.log" <<'EOF'
### verify-test-cmd: pytest; echo pwned
BLOCK commande de test refusée (liste blanche)
### rc=1
EOF
out=$(do_gate "$T/wl-block.log"); rc=$?
eq "$rc" "1" "3aa whitelist refus -> gate code 1"
printf '%s' "$out" | grep -q 'commande en échec' && ok "3ab gate BLOCK rc" || ko "3ab [$out]"

# --- 4. empty-hash ---
empty_hash=$(printf '' | sha256sum | awk '{print $1}')
out=$(bash "$S" empty-hash "$empty_hash"); rc=$?
eq "$rc" "1" "4a hash vide -> code 1"
eq "$out" "BLOCK empreinte de feature vide (aucun fichier ni critère trouvé)" "4b hash vide -> message BLOCK"
other_hash=$(printf 'contenu' | sha256sum | awk '{print $1}')
out=$(bash "$S" empty-hash "$other_hash"); rc=$?
eq "$rc" "0" "4c autre hash -> code 0"
eq "$out" "PASS" "4d autre hash -> PASS"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
