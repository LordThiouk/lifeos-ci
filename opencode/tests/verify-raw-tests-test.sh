#!/usr/bin/env bash
# Tests de opencode/verify-raw-tests.sh : extraction des commandes déclarées,
# exécution env minimal, porte de sortie brute (succès/échec) et empreinte vide.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../verify-raw-tests.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { if [ "$1" = "$2" ]; then ok "$3"; else ko "$3 (attendu [$2], obtenu [$1])"; fi; }

# --- 1. extract-cmds : 0, 1 et 2 commandes déclarées ---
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

# --- 2. run : commande verte / rouge / commande non autorisée / aucune commande ---
mkdir -p "$T/repo" "$T/stub-ok" "$T/stub-bad" "$T/stub-env"
cat > "$T/stub-ok/pytest" <<'EOF'
#!/bin/sh
echo "============================= test session starts =============================="
echo "============================== 3 passed in 0.01s ==============================="
exit 0
EOF
cat > "$T/stub-bad/pytest" <<'EOF'
#!/bin/sh
echo "boom" >&2
exit 7
EOF
cat > "$T/stub-env/pytest" <<'EOF'
#!/bin/sh
printf 'CI_TOKEN=%s\n' "${CI_TOKEN:-absent}"
EOF
chmod +x "$T/stub-ok/pytest" "$T/stub-bad/pytest" "$T/stub-env/pytest"

printf 'verify-test-cmd: pytest\n' > "$T/run-green.md"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-ok" bash "$S" run --prompt "$T/run-green.md" --dir "$T/repo" --out "$T/green.log"); rc=$?
eq "$rc" "0" "2a commande verte -> code 0"
if grep -q '^### verify-test-cmd: pytest$' "$T/green.log"; then
  ok "2b en-tête dans --out"
else
  ko "2b en-tête absent"
fi
if grep -q '^### rc=0$' "$T/green.log"; then
  ok "2c rc=0 dans --out"
else
  ko "2c rc=0 absent"
fi
if grep -q '3 passed' "$T/green.log"; then
  ok "2d sortie du test dans --out"
else
  ko "2d sortie --out absente"
fi
if printf '%s' "$out" | grep -q '3 passed'; then
  ok "2d2 sortie sur stdout"
else
  ko "2d2 stdout absent [$out]"
fi

printf 'verify-test-cmd: pytest\n' > "$T/run-red.md"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bad" bash "$S" run --prompt "$T/run-red.md" --dir "$T/repo" --out "$T/red.log" 2>&1); rc=$?
eq "$rc" "1" "2f commande rouge -> code 1"
if grep -q '^### rc=7$' "$T/red.log"; then
  ok "2g ### rc=7 dans --out"
else
  ko "2g ### rc=7 absent"
fi
if grep -q 'boom' "$T/red.log"; then
  ok "2h stderr capturé dans --out"
else
  ko "2h stderr absent"
fi

printf 'verify-test-cmd: echo bonjour\n' > "$T/run-unauth.md"
out=$(bash "$S" run --prompt "$T/run-unauth.md" --dir "$T/repo" --out "$T/unauth.log"); rc=$?
eq "$rc" "1" "2f2 commande non autorisée -> code 1"
if grep -q 'BLOCK commande de test refusée' "$T/unauth.log"; then
  ok "2f2 refus dans le log"
else
  ko "2f2 refus absent"
fi
if grep -v '^### verify-test-cmd:' "$T/unauth.log" | grep -q 'bonjour'; then
  ko "2f3 commande non autorisée non exécutée"
else
  ok "2f3 commande non autorisée non exécutée"
fi

printf 'verify-test-cmd: pytest\n' > "$T/run-env.md"
CI_TOKEN=secret-test VERIFY_RAW_TESTS_BIN="$T/stub-env" bash "$S" run --prompt "$T/run-env.md" --dir "$T/repo" --out "$T/env.log" >/dev/null
if grep -q 'CI_TOKEN=absent' "$T/env.log"; then
  ok "2i environnement minimal sans secret"
else
  ko "2i environnement non minimal"
fi

out=$(bash "$S" run --prompt "$T/p0" --dir "$T/repo" --out "$T/none.log"); rc=$?
eq "$rc" "0" "2j aucune commande -> code 0"
if grep -q '^### aucune commande déclarée$' "$T/none.log"; then
  ok "2k marqueur aucune commande"
else
  ko "2k marqueur absent"
fi

# --- 3. gate : signatures de succès / échec ---
cat > "$T/pytest-ok.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
platform linux -- Python
collected 5 items
tests/test_a.py .....
============================== 5 passed in 0.01s ===============================
### rc=0
EOF
out=$(bash "$S" gate --log "$T/pytest-ok.log"); rc=$?
eq "$rc" "0" "3a pytest vert (5 passed) -> code 0"
eq "$out" "PASS" "3b pytest vert -> PASS"

printf '### verify-test-cmd: pytest\n============================== 1 passed in 0.01s ===============================\n### rc=0\n' > "$T/no-session.log"
out=$(bash "$S" gate --log "$T/no-session.log"); rc=$?
eq "$rc" "1" "3c passed sans session -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3d passed sans session -> BLOCK"
else
  ko "3d [$out]"
fi

cat > "$T/failed.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
============================== 1 passed, 1 failed in 0.01s ===============================
### rc=0
EOF
out=$(bash "$S" gate --log "$T/failed.log"); rc=$?
eq "$rc" "1" "3e 1 failed -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3f 1 failed -> BLOCK"
else
  ko "3f [$out]"
fi

: > "$T/empty.log"
out=$(bash "$S" gate --log "$T/empty.log"); rc=$?
eq "$rc" "1" "3g log vide -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3h log vide -> BLOCK"
else
  ko "3h [$out]"
fi

cat > "$T/rc2.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
============================== 1 passed in 0.01s ===============================
### rc=2
EOF
out=$(bash "$S" gate --log "$T/rc2.log"); rc=$?
eq "$rc" "1" "3i ### rc=2 -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3j ### rc=2 -> BLOCK"
else
  ko "3j [$out]"
fi

printf '### verify-test-cmd: flutter test\n00:01 +1: All tests passed!\n### rc=0\n' > "$T/flutter.log"
out=$(bash "$S" gate --log "$T/flutter.log"); rc=$?
eq "$rc" "0" "3k flutter vert -> code 0"
eq "$out" "PASS" "3l flutter vert -> PASS"

printf '### verify-test-cmd: flutter test\n00:01 +0: All tests passed!\n### rc=0\n' > "$T/flutter-zero.log"
out=$(bash "$S" gate --log "$T/flutter-zero.log"); rc=$?
eq "$rc" "1" "3k2 flutter +0 All tests passed -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3k3 flutter +0 -> BLOCK"
else
  ko "3k3 [$out]"
fi

# Progression réelle : ligne +0: intermédiaire puis +1: + résumé → PASS
cat > "$T/flutter-progress.log" <<'EOF'
### verify-test-cmd: flutter test
00:00 +0: loading /tmp/app/test/widget_test.dart
00:01 +1: All tests passed!
### rc=0
EOF
out=$(bash "$S" gate --log "$T/flutter-progress.log"); rc=$?
eq "$rc" "0" "3k4 flutter progression +0 puis +1 -> code 0"
eq "$out" "PASS" "3k5 flutter progression -> PASS"

# --- 3m–3p. bloquants revue : faux log opencode, 0 passed, vrai 5 passed ---
cat > "$T/fake-opencode.log" <<'EOF'
# journal opencode (prompt + texte modèle) — PAS une sortie de commande
Je vais lancer les tests.
============================= test session starts ==============================
============================== 212 passed in 1.23s ===============================
Tous les tests passent.
EOF
out=$(bash "$S" gate --log "$T/fake-opencode.log"); rc=$?
eq "$rc" "1" "3m log opencode faux 212 passed sans cmd -> code 1"
if printf '%s' "$out" | grep -q 'aucune commande de test déclarée'; then
  ok "3n log opencode sans cmd -> BLOCK (ignore 212 passed)"
else
  ko "3n [$out]"
fi

out=$(bash "$S" gate --log "$T/none.log"); rc=$?
eq "$rc" "1" "3o marqueur aucune commande -> code 1"
if printf '%s' "$out" | grep -q 'aucune commande de test déclarée'; then
  ok "3p marqueur aucune commande -> BLOCK"
else
  ko "3p [$out]"
fi

cat > "$T/zero-passed.log" <<'EOF'
### verify-test-cmd: pytest -q
============================= test session starts ==============================
collected 0 items
============================== 0 passed in 0.01s ===============================
### rc=0
EOF
out=$(bash "$S" gate --log "$T/zero-passed.log"); rc=$?
eq "$rc" "1" "3q 0 passed -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3r 0 passed -> BLOCK"
else
  ko "3r [$out]"
fi

cat > "$T/zero-pass-dot.log" <<'EOF'
### verify-test-cmd: bun test
bun test
0 pass. 0 fail.
### rc=0
EOF
out=$(bash "$S" gate --log "$T/zero-pass-dot.log"); rc=$?
eq "$rc" "1" "3s 0 pass. -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3t 0 pass. -> BLOCK"
else
  ko "3t [$out]"
fi

cat > "$T/tests-zero.log" <<'EOF'
### verify-test-cmd: npm test
============================= test session starts ==============================
Tests: 0 passed, 0 failed
### rc=0
EOF
out=$(bash "$S" gate --log "$T/tests-zero.log"); rc=$?
eq "$rc" "1" "3u Tests: 0 passed -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3v Tests: 0 passed -> BLOCK"
else
  ko "3v [$out]"
fi

cat > "$T/no-tests-ran.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
no tests ran
### rc=0
EOF
out=$(bash "$S" gate --log "$T/no-tests-ran.log"); rc=$?
eq "$rc" "1" "3w no tests ran -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "3x no tests ran -> BLOCK"
else
  ko "3x [$out]"
fi

# vrai 5 passed issu de la cmd (déjà 3a/3b) — rejoue pour lisibilité du bloquant
out=$(bash "$S" gate --log "$T/pytest-ok.log"); rc=$?
eq "$rc" "0" "3y vrai 5 passed issu de la cmd -> code 0"
eq "$out" "PASS" "3z vrai 5 passed issu de la cmd -> PASS"

# --- 4. empty-hash : hash vide -> BLOCK ; autre hash -> PASS ---
empty_hash=$(printf '' | sha256sum | awk '{print $1}')
out=$(bash "$S" empty-hash "$empty_hash"); rc=$?
eq "$rc" "1" "4a hash vide -> code 1"
eq "$out" "BLOCK empreinte de feature vide (aucun fichier ni critère trouvé)" "4b hash vide -> message BLOCK"
other_hash=$(printf 'contenu' | sha256sum | awk '{print $1}')
out=$(bash "$S" empty-hash "$other_hash"); rc=$?
eq "$rc" "0" "4c autre hash -> code 0"
eq "$out" "PASS" "4d autre hash -> PASS"

# --- 5. validate-cmd : liste blanche et refus des injections ---
out=$(bash "$S" validate-cmd 'uv run --directory pkg pytest tests/unit/a.py'); rc=$?
eq "$rc" "0" "5a validate-cmd uv pytest -> PASS"
out=$(bash "$S" validate-cmd 'flutter test'); rc=$?
eq "$rc" "0" "5b validate-cmd flutter test -> PASS"
out=$(bash "$S" validate-cmd 'php artisan test --filter ExampleTest'); rc=$?
eq "$rc" "0" "5c validate-cmd php artisan test -> PASS"
out=$(bash "$S" validate-cmd 'pytest tests/a.py; echo pwned'); rc=$?
eq "$rc" "1" "5d validate-cmd ; injection -> refus"
if printf '%s' "$out" | grep -q '^BLOCK '; then
  ok "5e message BLOCK"
else
  ko "5e [$out]"
fi
out=$(bash "$S" validate-cmd 'pytest && true'); rc=$?
eq "$rc" "1" "5f validate-cmd && injection -> refus"
out=$(bash "$S" validate-cmd 'pytest | cat'); rc=$?
eq "$rc" "1" "5g validate-cmd pipe -> refus"
out=$(bash "$S" validate-cmd 'pytest $(id)'); rc=$?
eq "$rc" "1" "5h validate-cmd substitution -> refus"
out=$(bash "$S" validate-cmd 'pytest `id`'); rc=$?
eq "$rc" "1" "5i validate-cmd backtick -> refus"
out=$(bash "$S" validate-cmd 'pytest > /tmp/x'); rc=$?
eq "$rc" "1" "5j validate-cmd redirection -> refus"
out=$(bash "$S" validate-cmd 'echo bonjour'); rc=$?
eq "$rc" "1" "5k validate-cmd hors liste blanche -> refus"
out=$(bash "$S" validate-cmd 'pytest /tmp/x.py'); rc=$?
eq "$rc" "1" "5l validate-cmd chemin absolu -> refus"
out=$(bash "$S" validate-cmd 'pytest ../evil.py'); rc=$?
eq "$rc" "1" "5m validate-cmd traversée .. -> refus"
out=$(bash "$S" validate-cmd 'pytest -p evilplugin'); rc=$?
eq "$rc" "1" "5n validate-cmd option dangereuse -p -> refus"
# --- 5q. liste blanche stricte : options non autorisées refusées ---
for c in 'phpunit --bootstrap=/tmp/x tests' 'phpunit --bootstrap=evil.php tests'          'pytest -pfoo' 'pytest -o addopts=-pfoo' 'pytest --rootdir=/tmp/x'          'pytest --junitxml=/tmp/x tests' 'bun test -r evil.ts'          'go test -toolexec=evil ./pkg' 'go test -toolexec=evil ./...'          'pytest -r evil.ts' 'pytest --require evil.ts' 'pytest --setupFiles=evil.js'          'pytest --preload=evil.js' 'pytest -c evil.ini' 'pytest --config evil.ini'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "1" "5q refuse contournement [$c]"
done
out=$(bash "$S" validate-cmd 'uv run pytest tests/a.py'); rc=$?
eq "$rc" "0" "5q2 validate-cmd uv run pytest -> PASS"
out=$(bash "$S" validate-cmd 'php artisan test --filter=ExampleTest'); rc=$?
eq "$rc" "0" "5q3 validate-cmd php artisan --filter= -> PASS"

# --- 5r. guillemets déquotés, valeurs d'option, uv --directory, généricité ---
for c in 'pytest "-p" evil' 'pytest "-pfoo"' 'pytest "-o" addopts=-pfoo'          'pytest "--rootdir=/tmp"' 'pytest "/etc/passwd"' 'pytest '\''/etc/passwd'\'''          'pytest -p"foo"' 'pytest --rootdir="/tmp"'          'go test "-toolexec=x" ./pkg'          'uv run --directory /tmp pytest' 'uv run --directory=/tmp pytest'          'uv run --directory "/tmp" pytest' 'uv run --directory ../other pytest'          'pytest --maxfail=1 --rootdir=/tmp' 'go test -v ../pkg'          'pytest --maxfail=/tmp' 'phpunit --filter=/tmp'          'cargo test --package=../x'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "1" "5r BLOCKED [$c]"
done
for c in 'pytest -v' 'pytest -q' 'pytest --maxfail=1' 'pytest -k foo'          'pytest --tb=short' 'pytest --no-header'          'cargo test --all' 'cargo test --release' 'cargo test -p mypkg'          'bun test --coverage' 'bun test -t name' 'vitest --run'          'flutter test --coverage' 'flutter test --reporter expanded'          'go test -v ./pkg' 'go test ./...' 'go test ./pkg/...'          'go test -race -run TestFoo ./...'          './vendor/bin/phpunit' 'php vendor/bin/phpunit'          'phpunit --filter Foo' 'phpunit --testsuite Unit'          'uv run --directory sub pytest' 'uv run --directory=sub pytest'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "0" "5r ALLOWED [$c]"
done
# Cas discriminant : ./... est autorisé, donc le refus vient de -toolexec.
out=$(bash "$S" validate-cmd 'go test -toolexec=evil ./...'); rc=$?
eq "$rc" "1" "5s discriminant go -toolexec=evil ./... -> refus"
out=$(bash "$S" validate-cmd 'go test ./...'); rc=$?
eq "$rc" "0" "5s discriminant go ./... -> PASS"

# --- 6. run --cmds-file : valide, refus injection, vide fail-closed ---
mkdir -p "$T/stub-bin"
cat > "$T/stub-bin/pytest" <<'EOF'
#!/bin/sh
echo "============================= test session starts =============================="
echo "============================== 3 passed in 0.01s ==============================="
exit 0
EOF
chmod +x "$T/stub-bin/pytest"
printf '# commentaire\n\npytest\n' > "$T/cmds-valid.txt"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-valid.txt"   --dir "$T/repo" --out "$T/cmds-valid.log"); rc=$?
eq "$rc" "0" "6a --cmds-file valide -> code 0"
if grep -q '^### verify-test-cmd: pytest$' "$T/cmds-valid.log"; then
  ok "6b marqueur commande"
else
  ko "6b marqueur absent"
fi
if grep -q '^### rc=0$' "$T/cmds-valid.log"; then
  ok "6c marqueur rc=0"
else
  ko "6c rc=0 absent"
fi
if grep -q '3 passed' "$T/cmds-valid.log"; then
  ok "6d sortie du test dans le log"
else
  ko "6d sortie absente"
fi
out=$(bash "$S" gate --log "$T/cmds-valid.log"); rc=$?
eq "$rc" "0" "6e gate PASS sur log --cmds-file"
out=$(bash "$S" extract-cmds --cmds-file "$T/cmds-valid.txt"); rc=$?
eq "$out" "pytest" "6f extract-cmds --cmds-file ignore # et vides"

printf 'pytest; echo pwned\n' > "$T/cmds-danger.txt"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-danger.txt"   --dir "$T/repo" --out "$T/cmds-danger.log" 2>&1); rc=$?
eq "$rc" "1" "6g --cmds-file commande dangereuse -> code 1"
if grep -q 'BLOCK commande de test refusée' "$T/cmds-danger.log"; then
  ok "6h refus dans le log"
else
  ko "6h refus absent"
fi
if grep -q '^### rc=1$' "$T/cmds-danger.log"; then
  ok "6i rc=1 dans le log"
else
  ko "6i rc=1 absent"
fi
if grep -v '^### verify-test-cmd:' "$T/cmds-danger.log" | grep -q 'pwned'; then
  ko "6j exécution fuite"
else
  ok "6j commande dangereuse non exécutée"
fi

printf 'pytest && echo pwned\n' > "$T/cmds-danger2.txt"
VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-danger2.txt"   --dir "$T/repo" --out "$T/cmds-danger2.log" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "6k chaînage && refusé"

: > "$T/cmds-empty.txt"
printf '# seulement un commentaire\n\n' > "$T/cmds-comment.txt"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-empty.txt"   --dir "$T/repo" --out "$T/cmds-empty.log"); rc=$?
eq "$rc" "0" "6l fichier vide -> marqueur (rc 0)"
if grep -q '^### aucune commande déclarée$' "$T/cmds-empty.log"; then
  ok "6m marqueur aucune commande"
else
  ko "6m marqueur absent"
fi
out=$(bash "$S" gate --log "$T/cmds-empty.log"); rc=$?
eq "$rc" "1" "6n fichier vide -> gate code 1 (fail-closed)"
if printf '%s' "$out" | grep -q 'aucune commande de test déclarée'; then
  ok "6o gate BLOCK aucune commande"
else
  ko "6o [$out]"
fi
VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-comment.txt"   --dir "$T/repo" --out "$T/cmds-comment.log" >/dev/null
if grep -q '^### aucune commande déclarée$' "$T/cmds-comment.log"; then
  ok "6p commentaires seuls = aucune commande"
else
  ko "6p"
fi

# --- 7. uv : PATH restreint, détection générique et venv hors dépôt ---
mkdir -p "$T/uv-bin"
cat > "$T/uv-bin/uv" <<'EOF'
#!/bin/sh
printf 'uv_path=%s\n' "$PATH"
printf 'uv_venv=%s\n' "${UV_PROJECT_ENVIRONMENT:-}"
printf 'uv_cache=%s\n' "${UV_CACHE_DIR:-}"
echo "============================= test session starts =============================="
echo "============================== 1 passed in 0.01s ==============================="
exit 0
EOF
chmod +x "$T/uv-bin/uv"
printf 'verify-test-cmd: uv run pytest tests/a.py\n' > "$T/run-uv.md"

uv_repo="$T/uv-repo"
mkdir -p "$uv_repo"
git -C "$uv_repo" init -q
git -C "$uv_repo" config user.email t@t.t
git -C "$uv_repo" config user.name t
printf '[project]\nname = "demo"\n' > "$uv_repo/pyproject.toml"
printf 'version = 1\n' > "$uv_repo/uv.lock"
git -C "$uv_repo" add -A && git -C "$uv_repo" commit -qm init
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-bin" bash "$S" run --prompt "$T/run-uv.md"   --dir "$uv_repo" --out "$T/uv.log" 2>&1); rc=$?
eq "$rc" "0" "7a uv run pytest -> code 0"
if grep -Eq '^uv_path=.*:/usr/local/bin:/usr/bin:/bin$' "$T/uv.log"; then
  ok "7b PATH minimal conserve /usr/local/bin (uv)"
else
  ko "7b PATH minimal [$out]"
fi
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv.log" | head -n1)
if [ -n "$uv_venv" ] && [ "${uv_venv#"$uv_repo"}" = "$uv_venv" ]; then
  ok "7c UV_PROJECT_ENVIRONMENT hors de la cible"
else
  ko "7c UV_PROJECT_ENVIRONMENT [$uv_venv]"
fi
if [ ! -e "$uv_repo/.venv" ]; then
  ok "7d aucun .venv créé dans la cible"
else
  ko "7d .venv créé dans la cible"
fi
if [ -f "$uv_repo/uv.lock" ] && grep -qx 'version = 1' "$uv_repo/uv.lock"; then
  ok "7d2 uv.lock existant préservé"
else
  ko "7d2 uv.lock existant modifié"
fi
if [ -z "$(git -C "$uv_repo" status --porcelain)" ]; then
  ok "7e cible git propre après uv"
else
  ko "7e cible git salie : $(git -C "$uv_repo" status --porcelain)"
fi

mkdir -p "$T/uv-lock-bin"
cat > "$T/uv-lock-bin/uv" <<'EOF'
#!/bin/sh
printf 'resolved\n' > uv.lock
echo "============================= test session starts =============================="
echo "============================== 1 passed in 0.01s ==============================="
exit 0
EOF
chmod +x "$T/uv-lock-bin/uv"
lock_repo="$T/lock-repo"
mkdir -p "$lock_repo"
git -C "$lock_repo" init -q
git -C "$lock_repo" config user.email t@t.t
git -C "$lock_repo" config user.name t
printf '[project]\nname = "demo"\n' > "$lock_repo/pyproject.toml"
git -C "$lock_repo" add -A && git -C "$lock_repo" commit -qm init
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-lock-bin" bash "$S" run --prompt "$T/run-uv.md"   --dir "$lock_repo" --out "$T/lock.log" 2>&1); rc=$?
eq "$rc" "0" "7e2 uv run avec lock nouvellement créé -> code 0"
if [ ! -e "$lock_repo/uv.lock" ]; then
  ok "7e3 uv.lock nouvellement créé nettoyé"
else
  ko "7e3 uv.lock créé laissé dans la cible"
fi
if [ -z "$(git -C "$lock_repo" status --porcelain)" ]; then
  ok "7e4 cible git propre après nettoyage"
else
  ko "7e4 cible git salie : $(git -C "$lock_repo" status --porcelain)"
fi

venv_repo="$T/venv-repo"
mkdir -p "$venv_repo/.venv"
git -C "$venv_repo" init -q
git -C "$venv_repo" config user.email t@t.t
git -C "$venv_repo" config user.name t
printf '[project]\nname = "demo"\n' > "$venv_repo/pyproject.toml"
printf 'version = 1\n' > "$venv_repo/uv.lock"
printf 'existing\n' > "$venv_repo/.venv/marker"
git -C "$venv_repo" add -A && git -C "$venv_repo" commit -qm init
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-bin" bash "$S" run --prompt "$T/run-uv.md"   --dir "$venv_repo" --out "$T/venv.log" 2>&1); rc=$?
eq "$rc" "0" "7f dépôt avec .venv existant -> code 0"
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/venv.log" | head -n1)
if [ -z "$uv_venv" ]; then
  ok "7g .venv existant préservé"
else
  ko "7g UV_PROJECT_ENVIRONMENT imposé [$uv_venv]"
fi
if [ -f "$venv_repo/.venv/marker" ]; then
  ok "7h .venv existant intact"
else
  ko "7h .venv existant modifié"
fi

sub_repo="$T/sub-repo"
mkdir -p "$sub_repo/service"
git -C "$sub_repo" init -q
git -C "$sub_repo" config user.email t@t.t
git -C "$sub_repo" config user.name t
printf '[project]\nname = "svc"\n' > "$sub_repo/service/pyproject.toml"
printf 'version = 1\n' > "$sub_repo/service/uv.lock"
git -C "$sub_repo" add -A && git -C "$sub_repo" commit -qm init
printf 'verify-test-cmd: uv run --directory service pytest\n' > "$T/run-uv-sub.md"
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-bin" bash "$S" run --prompt "$T/run-uv-sub.md"   --dir "$sub_repo" --out "$T/uv-sub.log" 2>&1); rc=$?
eq "$rc" "0" "7i uv détecté dans un sous-dossier -> code 0"
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-sub.log" | head -n1)
if [ -n "$uv_venv" ]; then
  ok "7j sous-dossier uv -> venv hors cible"
else
  ko "7j venv non isolé [$uv_venv]"
fi
if [ ! -e "$sub_repo/service/.venv" ]; then
  ok "7k aucun .venv dans le sous-dossier"
else
  ko "7k .venv créé dans le sous-dossier"
fi
if [ -z "$(git -C "$sub_repo" status --porcelain)" ]; then
  ok "7l cible git propre (sous-dossier)"
else
  ko "7l cible git salie : $(git -C "$sub_repo" status --porcelain)"
fi

plain_repo="$T/plain-repo"
mkdir -p "$plain_repo" "$T/plain-bin"
printf '[tool]\nvalue = 1\n' > "$plain_repo/config.toml"
cat > "$T/plain-bin/pytest" <<'EOF'
#!/bin/sh
printf 'plain_uv_venv=%s\n' "${UV_PROJECT_ENVIRONMENT:-}"
echo "============================= test session starts =============================="
echo "============================== 1 passed in 0.01s ==============================="
exit 0
EOF
chmod +x "$T/plain-bin/pytest"
printf 'verify-test-cmd: pytest\n' > "$T/run-plain.md"
out=$(VERIFY_RAW_TESTS_BIN="$T/plain-bin" bash "$S" run --prompt "$T/run-plain.md"   --dir "$plain_repo" --out "$T/plain.log" 2>&1); rc=$?
eq "$rc" "0" "7m dépôt sans uv -> code 0"
if grep -q '^plain_uv_venv=$' "$T/plain.log"; then
  ok "7n aucun UV_PROJECT_ENVIRONMENT sans uv"
else
  ko "7n UV_PROJECT_ENVIRONMENT parasite [$out]"
fi

# --- 8. résolution générique des sous-projets uv ---
probe_bin="$T/uv-probe-bin"
mkdir -p "$probe_bin"
cat > "$probe_bin/uv" <<'EOF'
#!/bin/sh
printf 'uv_project=%s\n' "${UV_PROJECT:-}"
printf 'uv_venv=%s\n' "${UV_PROJECT_ENVIRONMENT:-}"
printf 'uv_frozen=%s\n' "${UV_FROZEN:-}"
printf 'uv_args=%s\n' "$*"
echo "============================= test session starts =============================="
echo "============================== 1 passed in 0.01s ==============================="
exit 0
EOF
chmod +x "$probe_bin/uv"

# 8a–8c. sous-projet sans pyproject à la racine, cible git propre
sub_only="$T/sub-only"
mkdir -p "$sub_only/projA/tests"
git -C "$sub_only" init -q
git -C "$sub_only" config user.email t@t.t
git -C "$sub_only" config user.name t
printf '[project]\nname = "a"\n' > "$sub_only/projA/pyproject.toml"
git -C "$sub_only" add -A && git -C "$sub_only" commit -qm init
sub_only_abs=$(cd "$sub_only" && pwd -P)
printf 'verify-test-cmd: uv run pytest projA/tests/test_a.py\n' > "$T/run-uv-subpath.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-subpath.md"   --dir "$sub_only" --out "$T/uv-subpath.log" 2>&1); rc=$?
eq "$rc" "0" "8a sous-projet uv sans pyproject racine -> code 0"
if grep -qx "uv_project=$sub_only_abs/projA" "$T/uv-subpath.log"; then
  ok "8b UV_PROJECT pointe le sous-projet résolu"
else
  ko "8b UV_PROJECT [$out]"
fi
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-subpath.log" | head -n1)
if [ -n "$uv_venv" ] && [ "${uv_venv#"$sub_only"}" = "$uv_venv" ]; then
  ok "8c venv sous-projet hors cible"
else
  ko "8c venv [$uv_venv]"
fi
if grep -qx 'uv_frozen=' "$T/uv-subpath.log"; then
  ok "8d sans uv.lock -> UV_FROZEN absent"
else
  ko "8d UV_FROZEN présent sans uv.lock"
fi
if [ ! -e "$sub_only/projA/.venv" ]; then
  ok "8e aucun .venv dans le sous-projet"
else
  ko "8e .venv créé dans le sous-projet"
fi
if [ -z "$(git -C "$sub_only" status --porcelain)" ]; then
  ok "8f cible git propre (sous-projet)"
else
  ko "8f cible git salie : $(git -C "$sub_only" status --porcelain)"
fi

# 8g. fallback : un seul pyproject.toml dans le dépôt
printf 'verify-test-cmd: uv run pytest tests/test_a.py\n' > "$T/run-uv-fallback.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-fallback.md"   --dir "$sub_only" --out "$T/uv-fallback.log" 2>&1); rc=$?
eq "$rc" "0" "8g fallback pyproject unique -> code 0"
if grep -qx "uv_project=$sub_only_abs/projA" "$T/uv-fallback.log"; then
  ok "8h fallback sélectionne l'unique pyproject"
else
  ko "8h fallback [$out]"
fi

# 8i–8n. deux sous-projets : venv distincts, UV_FROZEN seulement avec uv.lock
sub_two="$T/sub-two"
mkdir -p "$sub_two/alpha/tests" "$sub_two/beta/tests"
git -C "$sub_two" init -q
git -C "$sub_two" config user.email t@t.t
git -C "$sub_two" config user.name t
printf '[project]\nname = "alpha"\n' > "$sub_two/alpha/pyproject.toml"
printf 'version = 1\n' > "$sub_two/alpha/uv.lock"
printf '[project]\nname = "beta"\n' > "$sub_two/beta/pyproject.toml"
git -C "$sub_two" add -A && git -C "$sub_two" commit -qm init
sub_two_abs=$(cd "$sub_two" && pwd -P)
printf '%s\n' 'uv run pytest alpha/tests/test_a.py' 'uv run pytest beta/tests/test_b.py'   > "$T/cmds-two-uv.txt"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --cmds-file "$T/cmds-two-uv.txt"   --dir "$sub_two" --out "$T/uv-two.log" 2>&1); rc=$?
eq "$rc" "0" "8i deux sous-projets uv -> code 0"
venv_a=$(sed -n 's/^uv_venv=//p' "$T/uv-two.log" | sed -n '1p')
venv_b=$(sed -n 's/^uv_venv=//p' "$T/uv-two.log" | sed -n '2p')
if [ -n "$venv_a" ] && [ -n "$venv_b" ] && [ "$venv_a" != "$venv_b" ]; then
  ok "8j UV_PROJECT_ENVIRONMENT distincts par sous-projet"
else
  ko "8j venv [$venv_a] [$venv_b]"
fi
if [ "${venv_a#"$sub_two"}" = "$venv_a" ] && [ "${venv_b#"$sub_two"}" = "$venv_b" ]; then
  ok "8k venv des deux sous-projets hors cible"
else
  ko "8k venv hors cible [$venv_a] [$venv_b]"
fi
frozen_a=$(sed -n 's/^uv_frozen=//p' "$T/uv-two.log" | sed -n '1p')
frozen_b=$(sed -n 's/^uv_frozen=//p' "$T/uv-two.log" | sed -n '2p')
eq "$frozen_a" "1" "8l UV_FROZEN=1 pour le sous-projet avec uv.lock"
eq "$frozen_b" "" "8m UV_FROZEN absent pour le sous-projet sans uv.lock"
if grep -qx "uv_project=$sub_two_abs/alpha" "$T/uv-two.log"   && grep -qx "uv_project=$sub_two_abs/beta" "$T/uv-two.log"; then
  ok "8n UV_PROJECT résolu pour chaque sous-projet"
else
  ko "8n UV_PROJECT [$out]"
fi
if [ -z "$(git -C "$sub_two" status --porcelain)" ]; then
  ok "8o cible git propre (deux sous-projets)"
else
  ko "8o cible git salie : $(git -C "$sub_two" status --porcelain)"
fi

# 8p–8s. options --project / --no-project explicites non surchargées
sub_explicit="$T/sub-explicit"
mkdir -p "$sub_explicit/projX/tests"
git -C "$sub_explicit" init -q
git -C "$sub_explicit" config user.email t@t.t
git -C "$sub_explicit" config user.name t
printf '[project]\nname = "x"\n' > "$sub_explicit/projX/pyproject.toml"
git -C "$sub_explicit" add -A && git -C "$sub_explicit" commit -qm init
printf '%s\n' 'uv run --project projX pytest projX/tests/test_a.py'   'uv run --no-project pytest' > "$T/cmds-uv-explicit.txt"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --cmds-file "$T/cmds-uv-explicit.txt"   --dir "$sub_explicit" --out "$T/uv-explicit.log" 2>&1); rc=$?
eq "$rc" "0" "8p --project et --no-project explicites -> code 0"
eq "$(grep -c '^uv_project=$' "$T/uv-explicit.log")" "2"   "8q aucun UV_PROJECT injecté avec option explicite"
if grep -q '^uv_args=.*--project projX' "$T/uv-explicit.log"; then
  ok "8r --project conservé tel quel"
else
  ko "8r --project modifié [$out]"
fi
if grep -q '^uv_args=.*--no-project' "$T/uv-explicit.log"; then
  ok "8s --no-project conservé tel quel"
else
  ko "8s --no-project modifié [$out]"
fi

# 8t–8v. ambiguïté : chemins dans deux sous-projets différents
sub_amb="$T/sub-amb"
mkdir -p "$sub_amb/gamma/tests" "$sub_amb/delta/tests"
git -C "$sub_amb" init -q
git -C "$sub_amb" config user.email t@t.t
git -C "$sub_amb" config user.name t
printf '[project]\nname = "gamma"\n' > "$sub_amb/gamma/pyproject.toml"
printf '[project]\nname = "delta"\n' > "$sub_amb/delta/pyproject.toml"
git -C "$sub_amb" add -A && git -C "$sub_amb" commit -qm init
printf 'verify-test-cmd: uv run pytest gamma/tests/test_g.py delta/tests/test_d.py\n'   > "$T/run-uv-amb.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-amb.md"   --dir "$sub_amb" --out "$T/uv-amb.log" 2>&1); rc=$?
eq "$rc" "0" "8t cas ambigu -> code 0 (commande laissée telle quelle)"
if grep -q 'plusieurs sous-projets possibles' "$T/uv-amb.log"; then
  ok "8u ambiguïté signalée explicitement"
else
  ko "8u ambiguïté silencieuse"
fi
if grep -qx 'uv_project=' "$T/uv-amb.log"; then
  ok "8v aucun sous-projet deviné en cas d'ambiguïté"
else
  ko "8v UV_PROJECT imposé [$out]"
fi

for c in 'uv run --project sub pytest' 'uv run --project=sub pytest'          'uv run -C sub pytest' 'uv run -C=sub pytest'          'uv run --no-project pytest'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "0" "8w ALLOWED [$c]"
done
for c in 'uv run --project /tmp pytest' 'uv run --project=/tmp pytest'          'uv run --project ../x pytest' 'uv run --no-project=evil pytest'          'uv run -C /tmp pytest' 'uv run -C=/tmp pytest'          'uv run -C ../x pytest' 'uv run -C=../x pytest'          'uv run -C' 'uv run -C=' 'uv run -Csub pytest'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "1" "8x BLOCKED [$c]"
done

# 8y–8ae. évasion par lien symbolique hors de $dir (fail-closed)
ext_proj="$T/ext-project"
mkdir -p "$ext_proj/tests" "$ext_proj/.venv"
printf '[project]\nname = "ext"\n' > "$ext_proj/pyproject.toml"
printf 'external\n' > "$ext_proj/.venv/marker"
printf 'def test_ext(): pass\n' > "$ext_proj/tests/test_ext.py"

sym_dir_repo="$T/symlink-dir-repo"
mkdir -p "$sym_dir_repo"
git -C "$sym_dir_repo" init -q
git -C "$sym_dir_repo" config user.email t@t.t
git -C "$sym_dir_repo" config user.name t
ln -s "$ext_proj" "$sym_dir_repo/escape"
git -C "$sym_dir_repo" add -A && git -C "$sym_dir_repo" commit -qm init
printf 'verify-test-cmd: uv run pytest escape/tests/test_ext.py\n' > "$T/run-uv-symlink-dir.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-symlink-dir.md"   --dir "$sym_dir_repo" --out "$T/uv-symlink-dir.log" 2>&1); rc=$?
eq "$rc" "0" "8y symlink dossier hors cible -> code 0 (fail-closed)"
if grep -qx 'uv_project=' "$T/uv-symlink-dir.log"; then
  ok "8z symlink dossier externe non sélectionné comme projet"
else
  ko "8z évasion UV_PROJECT par symlink dossier [$out]"
fi
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-symlink-dir.log" | head -n1)
if [ -n "$uv_venv" ] && [ "${uv_venv#"$ext_proj"}" = "$uv_venv" ]; then
  ok "8aa venv du dossier symlink isolé hors projet externe"
else
  ko "8aa venv externe utilisé [$uv_venv]"
fi

sym_file_repo="$T/symlink-file-repo"
mkdir -p "$sym_file_repo/proj/tests"
git -C "$sym_file_repo" init -q
git -C "$sym_file_repo" config user.email t@t.t
git -C "$sym_file_repo" config user.name t
ln -s "$ext_proj/pyproject.toml" "$sym_file_repo/proj/pyproject.toml"
ln -s "$ext_proj/.venv" "$sym_file_repo/proj/.venv"
printf 'def test_a(): pass\n' > "$sym_file_repo/proj/tests/test_a.py"
git -C "$sym_file_repo" add -A && git -C "$sym_file_repo" commit -qm init
printf 'verify-test-cmd: uv run pytest proj/tests/test_a.py\n' > "$T/run-uv-symlink-file.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-symlink-file.md"   --dir "$sym_file_repo" --out "$T/uv-symlink-file.log" 2>&1); rc=$?
eq "$rc" "0" "8ab symlink pyproject hors cible -> code 0 (fail-closed)"
if grep -qx 'uv_project=' "$T/uv-symlink-file.log"; then
  ok "8ac symlink pyproject externe non sélectionné comme projet"
else
  ko "8ac évasion UV_PROJECT par symlink pyproject [$out]"
fi
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-symlink-file.log" | head -n1)
if [ -n "$uv_venv" ] && [ "${uv_venv#"$ext_proj"}" = "$uv_venv" ]   && [ "${uv_venv#"$sym_file_repo"}" = "$uv_venv" ]; then
  ok "8ad venv du pyproject symlink isolé hors cible"
else
  ko "8ad venv non isolé [$uv_venv]"
fi

real_sub_venv="$T/sub-venv-symlink"
mkdir -p "$real_sub_venv/proj/tests"
git -C "$real_sub_venv" init -q
git -C "$real_sub_venv" config user.email t@t.t
git -C "$real_sub_venv" config user.name t
printf '[project]\nname = "proj"\n' > "$real_sub_venv/proj/pyproject.toml"
ln -s "$ext_proj/.venv" "$real_sub_venv/proj/.venv"
printf 'def test_a(): pass\n' > "$real_sub_venv/proj/tests/test_a.py"
git -C "$real_sub_venv" add -A && git -C "$real_sub_venv" commit -qm init
real_sub_venv_abs=$(cd "$real_sub_venv" && pwd -P)
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-symlink-file.md"   --dir "$real_sub_venv" --out "$T/uv-venv-symlink.log" 2>&1); rc=$?
eq "$rc" "0" "8ae sous-projet avec .venv symlink externe -> code 0"
if grep -qx "uv_project=$real_sub_venv_abs/proj" "$T/uv-venv-symlink.log"; then
  ok "8af sous-projet réel sélectionné malgré .venv externe"
else
  ko "8af sous-projet non sélectionné [$out]"
fi
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-venv-symlink.log" | head -n1)
if [ -n "$uv_venv" ] && [ "${uv_venv#"$ext_proj"}" = "$uv_venv" ]   && [ "${uv_venv#"$real_sub_venv"}" = "$uv_venv" ]; then
  ok "8ag .venv symlink externe ne contourne pas UV_PROJECT_ENVIRONMENT"
else
  ko "8ag contournement UV_PROJECT_ENVIRONMENT [$uv_venv]"
fi

# 8ah–8am. options explicites --directory / -C / --project : refus fail-closed
# si la cible explicite est un symlink hors de $dir (jamais exécuter uv).
for opt in "--directory escape" "-C escape" "--project escape"; do
  label=${opt%% *}
  printf 'verify-test-cmd: uv run %s pytest\n' "$opt" > "$T/run-uv-explicit-escape.md"
  out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-explicit-escape.md" \
    --dir "$sym_dir_repo" --out "$T/uv-explicit-escape.log" 2>&1); rc=$?
  eq "$rc" "1" "8ah $label symlink hors cible -> code 1 (fail-closed)"
  if grep -q '^BLOCK uv: option de projet explicite hors du dépôt cible$' "$T/uv-explicit-escape.log" \
    && grep -q '^### rc=1$' "$T/uv-explicit-escape.log"; then
    ok "8ai $label symlink hors cible -> BLOCK rc=1"
  else
    ko "8ai $label symlink hors cible -> log [$out]"
  fi
  if grep -q '^uv_args=' "$T/uv-explicit-escape.log"; then
    ko "8aj $label symlink hors cible -> uv exécuté"
  else
    ok "8aj $label symlink hors cible -> uv non exécuté"
  fi
done
for opt in "--directory=escape" "-C=escape" "--project=escape"; do
  printf 'verify-test-cmd: uv run %s pytest\n' "$opt" > "$T/run-uv-explicit-escape-eq.md"
  out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-explicit-escape-eq.md" \
    --dir "$sym_dir_repo" --out "$T/uv-explicit-escape-eq.log" 2>&1); rc=$?
  eq "$rc" "1" "8ak $opt symlink hors cible -> code 1"
  if grep -q '^BLOCK uv: option de projet explicite hors du dépôt cible$' "$T/uv-explicit-escape-eq.log" \
    && ! grep -q '^uv_args=' "$T/uv-explicit-escape-eq.log"; then
    ok "8al $opt symlink hors cible -> BLOCK sans exécution"
  else
    ko "8al $opt symlink hors cible -> log [$out]"
  fi
done
printf 'verify-test-cmd: uv run --project proj pytest\n' > "$T/run-uv-explicit-pysym.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-explicit-pysym.md" \
  --dir "$sym_file_repo" --out "$T/uv-explicit-pysym.log" 2>&1); rc=$?
eq "$rc" "1" "8am pyproject.toml symlink hors cible -> code 1"
if grep -q '^BLOCK uv: option de projet explicite hors du dépôt cible$' "$T/uv-explicit-pysym.log" \
  && ! grep -q '^uv_args=' "$T/uv-explicit-pysym.log"; then
  ok "8am pyproject.toml hors cible -> BLOCK sans exécution"
else
  ko "8am pyproject.toml hors cible -> log [$out]"
fi

# 8an–8at. options explicites valides sous $dir : exécution et isolation venv.
for opt in "--directory service" "-C service" "--project service"; do
  label=${opt%% *}
  printf 'verify-test-cmd: uv run %s pytest\n' "$opt" > "$T/run-uv-explicit-valid.md"
  out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-explicit-valid.md" \
    --dir "$sub_repo" --out "$T/uv-explicit-valid.log" 2>&1); rc=$?
  eq "$rc" "0" "8an $label sous-dossier valide -> code 0"
  if grep -qx 'uv_project=' "$T/uv-explicit-valid.log" \
    && grep -q '^uv_args=.*service' "$T/uv-explicit-valid.log"; then
    ok "8ao $label option conservée sans UV_PROJECT imposé"
  else
    ko "8ao $label option/uv_project [$out]"
  fi
  uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-explicit-valid.log" | head -n1)
  if [ -n "$uv_venv" ] && [ "${uv_venv#"$sub_repo"}" = "$uv_venv" ]; then
    ok "8ap $label UV_PROJECT_ENVIRONMENT isolé hors cible"
  else
    ko "8ap $label venv [$uv_venv]"
  fi
  if grep -qx 'uv_frozen=1' "$T/uv-explicit-valid.log"; then
    ok "8aq $label UV_FROZEN=1 avec uv.lock réel"
  else
    ko "8aq $label UV_FROZEN absent"
  fi
  if [ ! -e "$sub_repo/service/.venv" ] \
    && [ -z "$(git -C "$sub_repo" status --porcelain)" ]; then
    ok "8ar $label aucun .venv et cible git propre"
  else
    ko "8ar $label cible salie"
  fi
done

# --- 9. projet uv déclaré (--uv-project) : dépôt à plusieurs projets ---
# Le test vit hors de tout projet : sans déclaration, aucun projet n'est imposé et
# un vrai uv ne trouverait pas pytest.
multi="$T/multi"
mkdir -p "$multi/engine/tests" "$multi/svc/tests" "$multi/aux/inv"
printf '[project]\nname = "s"\n' > "$multi/svc/pyproject.toml"
printf 'version = 1\n' > "$multi/svc/uv.lock"
printf '[project]\nname = "i"\n' > "$multi/aux/inv/pyproject.toml"
: > "$multi/engine/tests/test_x.py"
: > "$multi/svc/tests/test_y.py"
mkdir -p "$T/dehors"; printf '[project]\nname = "o"\n' > "$T/dehors/pyproject.toml"
ln -s "$T/dehors" "$multi/evade"
multi_abs=$(cd "$multi" && pwd -P)
strict_bin="$T/uv-strict-bin"
mkdir -p "$strict_bin"
cat > "$strict_bin/uv" <<'EOF'
#!/bin/sh
printf 'uv_project=%s\n' "${UV_PROJECT:-}"
printf 'uv_venv=%s\n' "${UV_PROJECT_ENVIRONMENT:-}"
printf 'uv_frozen=%s\n' "${UV_FROZEN:-}"
case " $* " in *" --project "*) ;; *)
  [ -n "${UV_PROJECT:-}" ] || { echo 'error: Failed to spawn: `pytest`'; exit 2; } ;;
esac
echo "============================= test session starts =============================="
echo "============================== 1 passed in 0.01s ==============================="
EOF
chmod +x "$strict_bin/uv"
run9() { # <commande> <log> [options…]
  printf '%s\n' "$1" > "$T/c9"; local log=$2; shift 2
  VERIFY_RAW_TESTS_BIN="$strict_bin" bash "$S" run --cmds-file "$T/c9" --dir "$multi" --out "$log" "$@" >"$T/o9" 2>&1
}
rc=0; run9 'uv run pytest engine/tests/test_x.py' "$T/9a.log" || rc=$?
eq "$rc" "1" "9a deux projets sans déclaration -> échec (pytest introuvable)"
rc=0; run9 'uv run pytest engine/tests/test_x.py' "$T/9b.log" --uv-project svc || rc=$?
eq "$rc" "0" "9b projet déclaré -> code 0"
eq "$(sed -n 's/^uv_project=//p' "$T/9b.log")" "$multi_abs/svc" "9c UV_PROJECT = projet déclaré"
eq "$(sed -n 's/^uv_frozen=//p' "$T/9b.log")" "1" "9d uv.lock du projet déclaré respecté"
case "$(sed -n 's/^uv_venv=//p' "$T/9b.log")" in
  ""|"$multi_abs"*) ko "9e venv absent ou dans la cible" ;;
  *) ok "9e venv hors de la cible" ;;
esac
eq "$(bash "$S" gate --log "$T/9b.log" 2>&1)" "PASS" "9f porte PASS avec le projet déclaré"
rc=0; run9 'uv run pytest svc/tests/test_y.py' "$T/9g.log" --uv-project aux/inv || rc=$?
eq "$(sed -n 's/^uv_project=//p' "$T/9g.log")" "$multi_abs/svc" "9g le chemin de la commande prime"
rc=0; run9 'uv run --project aux/inv pytest engine/tests/test_x.py' "$T/9h.log" --uv-project svc || rc=$?
eq "$rc:$(sed -n 's/^uv_project=//p' "$T/9h.log")" "0:" "9h l'option explicite de la commande prime"
for bad in ../dehors /tmp absent engine evade 'a b' -x; do
  rc=0; rm -f "$T/9i.log"
  run9 'uv run pytest engine/tests/test_x.py' "$T/9i.log" --uv-project "$bad" || rc=$?
  if [ "$rc" -eq 2 ] && [ ! -s "$T/9i.log" ]; then
    ok "9i projet refusé avant toute commande : $bad"
  else
    ko "9i projet accepté : $bad (rc=$rc)"
  fi
done


# cargo : une ligne « test result: ok » par binaire ; les binaires filtrés affichent
# « 0 passed » sans que ce soit un échec, mais chaque commande doit exécuter un test.
cargo_block() { # <commande> <ligne de résultat…>
  local cmd=$1; shift
  printf '### verify-test-cmd: %s\n' "$cmd"
  printf '%s\n' "$@"
  printf '### rc=0\n'
}
cargo_gate() { bash "$S" gate --log "$T/cargo.log" 2>&1; }
ran='test result: ok. 3 passed; 0 failed; 0 ignored; 0 measured; 60 filtered out; finished in 0.27s'
none='test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 1 filtered out; finished in 0.00s'
red='test result: FAILED. 2 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.10s'

cargo_block 'cargo test -p demo roundtrip' 'running 3 tests' "$ran" > "$T/cargo.log"
eq "$(cargo_gate)" "PASS" "cargo : tests passés"
cargo_block 'cargo test --manifest-path sub/Cargo.toml -p demo x' "$ran" "$none" > "$T/cargo.log"
eq "$(cargo_gate)" "PASS" "cargo : binaire filtré à 0 à côté d'un test passé"
cargo_block 'cargo test -p demo absent' "$none" > "$T/cargo.log"
cargo_gate >/dev/null; eq "$?" "1" "cargo : aucune exécution = BLOCK"
{ cargo_block 'cargo test -p demo a' "$ran"; cargo_block 'cargo test -p demo absent' "$none"; } > "$T/cargo.log"
cargo_gate >/dev/null; eq "$?" "1" "cargo : une commande vide n'est pas couverte par une autre"
cargo_block 'cargo test -p demo a' "$red" > "$T/cargo.log"
cargo_gate >/dev/null; eq "$?" "1" "cargo : FAILED = BLOCK"
{ cargo_block 'cargo test -p demo a' "$ran"; cargo_block 'pytest -q' 'test session starts' "$none"; } > "$T/cargo.log"
cargo_gate >/dev/null; eq "$?" "1" "cargo : la ligne à 0 n'est ignorée que dans un bloc cargo"
# --- 10. Plafond par commande réglable (défaut 45 min, borné 110) : coupé = BLOCK explicite ---
mkdir -p "$T/stub-slow"
cat > "$T/stub-slow/pytest" <<'EOF'
#!/bin/sh
sleep 5
echo "3 passed"
EOF
chmod +x "$T/stub-slow/pytest"
printf 'pytest\n' > "$T/slow-cmds.txt"
# Durée réelle raccourcie par le crochet de test (secondes) ; le plafond affiché
# reste celui en minutes (défaut 45 sans --timeout-min).
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-slow" VERIFY_RAW_TEST_TIMEOUT_SECONDS=1 \
  bash "$S" run --cmds-file "$T/slow-cmds.txt" --dir "$T/repo" --out "$T/slow.log" 2>&1); rc=$?
eq "$rc" "1" "10a commande coupée au plafond -> code 1"
if grep -q '^BLOCK test coupé au plafond de 45 min' "$T/slow.log"; then
  ok "10b BLOCK plafond (défaut 45 min) écrit dans le log"
else
  ko "10b ligne BLOCK plafond absente du log"
fi
if grep -q '^### rc=124$' "$T/slow.log"; then
  ok "10c rc=124 dans le log"
else
  ko "10c rc=124 absent du log"
fi
gate_out=$(bash "$S" gate --log "$T/slow.log" 2>&1); rc=$?
eq "$rc" "1" "10d gate refuse un test coupé au plafond"
case "$gate_out" in
  *"BLOCK test coupé au plafond de 45 min"*) ok "10e gate nomme le plafond" ;;
  *) ko "10e gate muet sur le plafond [$gate_out]" ;;
esac
# Borne : le plafond ne peut pas dépasser le timeout du job (110 min).
bash "$S" run --cmds-file "$T/slow-cmds.txt" --dir "$T/repo" --out "$T/badcap.log" \
  --timeout-min 111 >/dev/null 2>&1; rc=$?
eq "$rc" "2" "10f --timeout-min 111 refusé (borne timeout du job)"
bash "$S" run --cmds-file "$T/slow-cmds.txt" --dir "$T/repo" --out "$T/badcap0.log" \
  --timeout-min 0 >/dev/null 2>&1; rc=$?
eq "$rc" "2" "10g --timeout-min 0 refusé"
err=$(RAW_TEST_TIMEOUT_MINUTES=abc bash "$S" run --cmds-file "$T/slow-cmds.txt" --dir "$T/repo" \
  --out "$T/badenv.log" 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q '1 à 110'; then
  ok "10h RAW_TEST_TIMEOUT_MINUTES invalide refusé"
else
  ko "10h RAW_TEST_TIMEOUT_MINUTES invalide accepté (rc=$rc)"
fi
# rc=124 artisanal sans ligne BLOCK : la porte bloque quand même (jamais PASS).
{ printf '### verify-test-cmd: pytest\n3 passed in 0.01s\n### rc=124\n'; } > "$T/cut.log"
gate_out=$(bash "$S" gate --log "$T/cut.log" 2>&1); rc=$?
eq "$rc" "1" "10i rc=124 sans ligne BLOCK -> BLOCK quand même"
case "$gate_out" in
  PASS) ko "10j un test coupé ne doit jamais passer la porte" ;;
  *) ok "10j jamais PASS sur coupure" ;;
esac

# --- 11. Porte qui ne compte aucune commande : BLOCK explicite (jamais PASS) + cause ---
printf '### aucune commande déclarée\n' > "$T/zero-none.log"
out=$(bash "$S" gate --log "$T/zero-none.log" 2>&1); rc=$?
eq "$rc" "1" "11a aucune commande extraite -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK aucune commande de test comptée' \
   && printf '%s' "$out" | grep -q 'cause: commande non extraite'; then
  ok "11b aucune commande extraite -> BLOCK explicite + cause"
else
  ko "11b [$out]"
fi
: > "$T/zero-empty.log"
out=$(bash "$S" gate --log "$T/zero-empty.log" 2>&1); rc=$?
eq "$rc" "1" "11c sortie vide -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK aucune commande de test comptée' \
   && printf '%s' "$out" | grep -q 'cause: sortie vide'; then
  ok "11d sortie vide -> BLOCK explicite + cause"
else
  ko "11d [$out]"
fi
printf '### verify-test-cmd: pytest\n5 passed in 0.01s\n' > "$T/zero-norc.log"
out=$(bash "$S" gate --log "$T/zero-norc.log" 2>&1); rc=$?
eq "$rc" "1" "11e commande sans code retour -> code 1"
if printf '%s' "$out" | grep -q '^BLOCK aucune commande de test comptée' \
   && printf '%s' "$out" | grep -q 'cause: sortie vide ou commande interrompue'; then
  ok "11f commande sans code retour -> BLOCK explicite + cause (jamais PASS)"
else
  ko "11f [$out]"
fi

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
