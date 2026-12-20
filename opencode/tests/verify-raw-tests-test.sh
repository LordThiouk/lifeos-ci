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
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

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
grep -q '^### verify-test-cmd: pytest$' "$T/green.log" && ok "2b en-tête dans --out" || ko "2b en-tête absent"
grep -q '^### rc=0$' "$T/green.log" && ok "2c rc=0 dans --out" || ko "2c rc=0 absent"
grep -q '3 passed' "$T/green.log" && ok "2d sortie du test dans --out" || ko "2d sortie --out absente"
printf '%s' "$out" | grep -q '3 passed' && ok "2d2 sortie sur stdout" || ko "2d2 stdout absent [$out]"

printf 'verify-test-cmd: pytest\n' > "$T/run-red.md"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bad" bash "$S" run --prompt "$T/run-red.md" --dir "$T/repo" --out "$T/red.log" 2>&1); rc=$?
eq "$rc" "1" "2f commande rouge -> code 1"
grep -q '^### rc=7$' "$T/red.log" && ok "2g ### rc=7 dans --out" || ko "2g ### rc=7 absent"
grep -q 'boom' "$T/red.log" && ok "2h stderr capturé dans --out" || ko "2h stderr absent"

printf 'verify-test-cmd: echo bonjour\n' > "$T/run-unauth.md"
out=$(bash "$S" run --prompt "$T/run-unauth.md" --dir "$T/repo" --out "$T/unauth.log"); rc=$?
eq "$rc" "1" "2f2 commande non autorisée -> code 1"
grep -q 'BLOCK commande de test refusée' "$T/unauth.log" && ok "2f2 refus dans le log" || ko "2f2 refus absent"
if grep -v '^### verify-test-cmd:' "$T/unauth.log" | grep -q 'bonjour'; then
  ko "2f3 commande non autorisée non exécutée"
else
  ok "2f3 commande non autorisée non exécutée"
fi

printf 'verify-test-cmd: pytest\n' > "$T/run-env.md"
CI_TOKEN=secret-test VERIFY_RAW_TESTS_BIN="$T/stub-env" bash "$S" run --prompt "$T/run-env.md" --dir "$T/repo" --out "$T/env.log" >/dev/null
grep -q 'CI_TOKEN=absent' "$T/env.log" && ok "2i environnement minimal sans secret" || ko "2i environnement non minimal"

out=$(bash "$S" run --prompt "$T/p0" --dir "$T/repo" --out "$T/none.log"); rc=$?
eq "$rc" "0" "2j aucune commande -> code 0"
grep -q '^### aucune commande déclarée$' "$T/none.log" && ok "2k marqueur aucune commande" || ko "2k marqueur absent"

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
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3d passed sans session -> BLOCK" || ko "3d [$out]"

cat > "$T/failed.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
============================== 1 passed, 1 failed in 0.01s ===============================
### rc=0
EOF
out=$(bash "$S" gate --log "$T/failed.log"); rc=$?
eq "$rc" "1" "3e 1 failed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3f 1 failed -> BLOCK" || ko "3f [$out]"

: > "$T/empty.log"
out=$(bash "$S" gate --log "$T/empty.log"); rc=$?
eq "$rc" "1" "3g log vide -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3h log vide -> BLOCK" || ko "3h [$out]"

cat > "$T/rc2.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
============================== 1 passed in 0.01s ===============================
### rc=2
EOF
out=$(bash "$S" gate --log "$T/rc2.log"); rc=$?
eq "$rc" "1" "3i ### rc=2 -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3j ### rc=2 -> BLOCK" || ko "3j [$out]"

printf '### verify-test-cmd: flutter test\n00:01 +1: All tests passed!\n### rc=0\n' > "$T/flutter.log"
out=$(bash "$S" gate --log "$T/flutter.log"); rc=$?
eq "$rc" "0" "3k flutter vert -> code 0"
eq "$out" "PASS" "3l flutter vert -> PASS"

printf '### verify-test-cmd: flutter test\n00:01 +0: All tests passed!\n### rc=0\n' > "$T/flutter-zero.log"
out=$(bash "$S" gate --log "$T/flutter-zero.log"); rc=$?
eq "$rc" "1" "3k2 flutter +0 All tests passed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3k3 flutter +0 -> BLOCK" || ko "3k3 [$out]"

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
printf '%s' "$out" | grep -q 'aucune commande de test déclarée' \
  && ok "3n log opencode sans cmd -> BLOCK (ignore 212 passed)" \
  || ko "3n [$out]"

out=$(bash "$S" gate --log "$T/none.log"); rc=$?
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
out=$(bash "$S" gate --log "$T/zero-passed.log"); rc=$?
eq "$rc" "1" "3q 0 passed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3r 0 passed -> BLOCK" || ko "3r [$out]"

cat > "$T/zero-pass-dot.log" <<'EOF'
### verify-test-cmd: bun test
bun test
0 pass. 0 fail.
### rc=0
EOF
out=$(bash "$S" gate --log "$T/zero-pass-dot.log"); rc=$?
eq "$rc" "1" "3s 0 pass. -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3t 0 pass. -> BLOCK" || ko "3t [$out]"

cat > "$T/tests-zero.log" <<'EOF'
### verify-test-cmd: npm test
============================= test session starts ==============================
Tests: 0 passed, 0 failed
### rc=0
EOF
out=$(bash "$S" gate --log "$T/tests-zero.log"); rc=$?
eq "$rc" "1" "3u Tests: 0 passed -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3v Tests: 0 passed -> BLOCK" || ko "3v [$out]"

cat > "$T/no-tests-ran.log" <<'EOF'
### verify-test-cmd: pytest
============================= test session starts ==============================
no tests ran
### rc=0
EOF
out=$(bash "$S" gate --log "$T/no-tests-ran.log"); rc=$?
eq "$rc" "1" "3w no tests ran -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "3x no tests ran -> BLOCK" || ko "3x [$out]"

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
printf '%s' "$out" | grep -q '^BLOCK ' && ok "5e message BLOCK" || ko "5e [$out]"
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
for c in 'phpunit --bootstrap=/tmp/x tests' 'phpunit --bootstrap=evil.php tests' \
         'pytest -pfoo' 'pytest -o addopts=-pfoo' 'pytest --rootdir=/tmp/x' \
         'pytest --junitxml=/tmp/x tests' 'bun test -r evil.ts' \
         'go test -toolexec=evil ./pkg' 'go test -toolexec=evil ./...' \
         'pytest -r evil.ts' 'pytest --require evil.ts' 'pytest --setupFiles=evil.js' \
         'pytest --preload=evil.js' 'pytest -c evil.ini' 'pytest --config evil.ini'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "1" "5q refuse contournement [$c]"
done
out=$(bash "$S" validate-cmd 'uv run pytest tests/a.py'); rc=$?
eq "$rc" "0" "5q2 validate-cmd uv run pytest -> PASS"
out=$(bash "$S" validate-cmd 'php artisan test --filter=ExampleTest'); rc=$?
eq "$rc" "0" "5q3 validate-cmd php artisan --filter= -> PASS"

# --- 5r. guillemets déquotés, valeurs d'option, uv --directory, généricité ---
for c in 'pytest "-p" evil' 'pytest "-pfoo"' 'pytest "-o" addopts=-pfoo' \
         'pytest "--rootdir=/tmp"' 'pytest "/etc/passwd"' 'pytest '\''/etc/passwd'\''' \
         'pytest -p"foo"' 'pytest --rootdir="/tmp"' \
         'go test "-toolexec=x" ./pkg' \
         'uv run --directory /tmp pytest' 'uv run --directory=/tmp pytest' \
         'uv run --directory "/tmp" pytest' 'uv run --directory ../other pytest' \
         'pytest --maxfail=1 --rootdir=/tmp' 'go test -v ../pkg' \
         'pytest --maxfail=/tmp' 'phpunit --filter=/tmp' \
         'cargo test --package=../x'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "1" "5r BLOCKED [$c]"
done
for c in 'pytest -v' 'pytest -q' 'pytest --maxfail=1' 'pytest -k foo' \
         'pytest --tb=short' 'pytest --no-header' \
         'cargo test --all' 'cargo test --release' 'cargo test -p mypkg' \
         'bun test --coverage' 'bun test -t name' 'vitest --run' \
         'flutter test --coverage' 'flutter test --reporter expanded' \
         'go test -v ./pkg' 'go test ./...' 'go test ./pkg/...' \
         'go test -race -run TestFoo ./...' \
         './vendor/bin/phpunit' 'php vendor/bin/phpunit' \
         'phpunit --filter Foo' 'phpunit --testsuite Unit' \
         'uv run --directory sub pytest' 'uv run --directory=sub pytest'; do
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
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-valid.txt" \
  --dir "$T/repo" --out "$T/cmds-valid.log"); rc=$?
eq "$rc" "0" "6a --cmds-file valide -> code 0"
grep -q '^### verify-test-cmd: pytest$' "$T/cmds-valid.log" && ok "6b marqueur commande" || ko "6b marqueur absent"
grep -q '^### rc=0$' "$T/cmds-valid.log" && ok "6c marqueur rc=0" || ko "6c rc=0 absent"
grep -q '3 passed' "$T/cmds-valid.log" && ok "6d sortie du test dans le log" || ko "6d sortie absente"
out=$(bash "$S" gate --log "$T/cmds-valid.log"); rc=$?
eq "$rc" "0" "6e gate PASS sur log --cmds-file"
out=$(bash "$S" extract-cmds --cmds-file "$T/cmds-valid.txt"); rc=$?
eq "$out" "pytest" "6f extract-cmds --cmds-file ignore # et vides"

printf 'pytest; echo pwned\n' > "$T/cmds-danger.txt"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-danger.txt" \
  --dir "$T/repo" --out "$T/cmds-danger.log" 2>&1); rc=$?
eq "$rc" "1" "6g --cmds-file commande dangereuse -> code 1"
grep -q 'BLOCK commande de test refusée' "$T/cmds-danger.log" && ok "6h refus dans le log" || ko "6h refus absent"
grep -q '^### rc=1$' "$T/cmds-danger.log" && ok "6i rc=1 dans le log" || ko "6i rc=1 absent"
if grep -v '^### verify-test-cmd:' "$T/cmds-danger.log" | grep -q 'pwned'; then
  ko "6j exécution fuite"
else
  ok "6j commande dangereuse non exécutée"
fi

printf 'pytest && echo pwned\n' > "$T/cmds-danger2.txt"
VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-danger2.txt" \
  --dir "$T/repo" --out "$T/cmds-danger2.log" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "6k chaînage && refusé"

: > "$T/cmds-empty.txt"
printf '# seulement un commentaire\n\n' > "$T/cmds-comment.txt"
out=$(VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-empty.txt" \
  --dir "$T/repo" --out "$T/cmds-empty.log"); rc=$?
eq "$rc" "0" "6l fichier vide -> marqueur (rc 0)"
grep -q '^### aucune commande déclarée$' "$T/cmds-empty.log" && ok "6m marqueur aucune commande" || ko "6m marqueur absent"
out=$(bash "$S" gate --log "$T/cmds-empty.log"); rc=$?
eq "$rc" "1" "6n fichier vide -> gate code 1 (fail-closed)"
printf '%s' "$out" | grep -q 'aucune commande de test déclarée' && ok "6o gate BLOCK aucune commande" || ko "6o [$out]"
VERIFY_RAW_TESTS_BIN="$T/stub-bin" bash "$S" run --cmds-file "$T/cmds-comment.txt" \
  --dir "$T/repo" --out "$T/cmds-comment.log" >/dev/null
grep -q '^### aucune commande déclarée$' "$T/cmds-comment.log" && ok "6p commentaires seuls = aucune commande" || ko "6p"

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
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-bin" bash "$S" run --prompt "$T/run-uv.md" \
  --dir "$uv_repo" --out "$T/uv.log" 2>&1); rc=$?
eq "$rc" "0" "7a uv run pytest -> code 0"
grep -Eq '^uv_path=.*:/usr/local/bin:/usr/bin:/bin$' "$T/uv.log" \
  && ok "7b PATH minimal conserve /usr/local/bin (uv)" || ko "7b PATH minimal [$out]"
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv.log" | head -n1)
[ -n "$uv_venv" ] && [ "${uv_venv#"$uv_repo"}" = "$uv_venv" ] \
  && ok "7c UV_PROJECT_ENVIRONMENT hors de la cible" || ko "7c UV_PROJECT_ENVIRONMENT [$uv_venv]"
[ ! -e "$uv_repo/.venv" ] && ok "7d aucun .venv créé dans la cible" || ko "7d .venv créé dans la cible"
[ -f "$uv_repo/uv.lock" ] && grep -qx 'version = 1' "$uv_repo/uv.lock" \
  && ok "7d2 uv.lock existant préservé" || ko "7d2 uv.lock existant modifié"
[ -z "$(git -C "$uv_repo" status --porcelain)" ] && ok "7e cible git propre après uv" \
  || ko "7e cible git salie : $(git -C "$uv_repo" status --porcelain)"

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
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-lock-bin" bash "$S" run --prompt "$T/run-uv.md" \
  --dir "$lock_repo" --out "$T/lock.log" 2>&1); rc=$?
eq "$rc" "0" "7e2 uv run avec lock nouvellement créé -> code 0"
[ ! -e "$lock_repo/uv.lock" ] && ok "7e3 uv.lock nouvellement créé nettoyé" \
  || ko "7e3 uv.lock créé laissé dans la cible"
[ -z "$(git -C "$lock_repo" status --porcelain)" ] && ok "7e4 cible git propre après nettoyage" \
  || ko "7e4 cible git salie : $(git -C "$lock_repo" status --porcelain)"

venv_repo="$T/venv-repo"
mkdir -p "$venv_repo/.venv"
git -C "$venv_repo" init -q
git -C "$venv_repo" config user.email t@t.t
git -C "$venv_repo" config user.name t
printf '[project]\nname = "demo"\n' > "$venv_repo/pyproject.toml"
printf 'version = 1\n' > "$venv_repo/uv.lock"
printf 'existing\n' > "$venv_repo/.venv/marker"
git -C "$venv_repo" add -A && git -C "$venv_repo" commit -qm init
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-bin" bash "$S" run --prompt "$T/run-uv.md" \
  --dir "$venv_repo" --out "$T/venv.log" 2>&1); rc=$?
eq "$rc" "0" "7f dépôt avec .venv existant -> code 0"
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/venv.log" | head -n1)
[ -z "$uv_venv" ] && ok "7g .venv existant préservé" || ko "7g UV_PROJECT_ENVIRONMENT imposé [$uv_venv]"
[ -f "$venv_repo/.venv/marker" ] && ok "7h .venv existant intact" || ko "7h .venv existant modifié"

sub_repo="$T/sub-repo"
mkdir -p "$sub_repo/service"
git -C "$sub_repo" init -q
git -C "$sub_repo" config user.email t@t.t
git -C "$sub_repo" config user.name t
printf '[project]\nname = "svc"\n' > "$sub_repo/service/pyproject.toml"
printf 'version = 1\n' > "$sub_repo/service/uv.lock"
git -C "$sub_repo" add -A && git -C "$sub_repo" commit -qm init
printf 'verify-test-cmd: uv run --directory service pytest\n' > "$T/run-uv-sub.md"
out=$(VERIFY_RAW_TESTS_BIN="$T/uv-bin" bash "$S" run --prompt "$T/run-uv-sub.md" \
  --dir "$sub_repo" --out "$T/uv-sub.log" 2>&1); rc=$?
eq "$rc" "0" "7i uv détecté dans un sous-dossier -> code 0"
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-sub.log" | head -n1)
[ -n "$uv_venv" ] && ok "7j sous-dossier uv -> venv hors cible" || ko "7j venv non isolé [$uv_venv]"
[ ! -e "$sub_repo/service/.venv" ] && ok "7k aucun .venv dans le sous-dossier" \
  || ko "7k .venv créé dans le sous-dossier"
[ -z "$(git -C "$sub_repo" status --porcelain)" ] && ok "7l cible git propre (sous-dossier)" \
  || ko "7l cible git salie : $(git -C "$sub_repo" status --porcelain)"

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
out=$(VERIFY_RAW_TESTS_BIN="$T/plain-bin" bash "$S" run --prompt "$T/run-plain.md" \
  --dir "$plain_repo" --out "$T/plain.log" 2>&1); rc=$?
eq "$rc" "0" "7m dépôt sans uv -> code 0"
grep -q '^plain_uv_venv=$' "$T/plain.log" && ok "7n aucun UV_PROJECT_ENVIRONMENT sans uv" \
  || ko "7n UV_PROJECT_ENVIRONMENT parasite [$out]"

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
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-subpath.md" \
  --dir "$sub_only" --out "$T/uv-subpath.log" 2>&1); rc=$?
eq "$rc" "0" "8a sous-projet uv sans pyproject racine -> code 0"
grep -qx "uv_project=$sub_only_abs/projA" "$T/uv-subpath.log" \
  && ok "8b UV_PROJECT pointe le sous-projet résolu" || ko "8b UV_PROJECT [$out]"
uv_venv=$(sed -n 's/^uv_venv=//p' "$T/uv-subpath.log" | head -n1)
[ -n "$uv_venv" ] && [ "${uv_venv#"$sub_only"}" = "$uv_venv" ] \
  && ok "8c venv sous-projet hors cible" || ko "8c venv [$uv_venv]"
grep -qx 'uv_frozen=' "$T/uv-subpath.log" && ok "8d sans uv.lock -> UV_FROZEN absent" \
  || ko "8d UV_FROZEN présent sans uv.lock"
[ ! -e "$sub_only/projA/.venv" ] && ok "8e aucun .venv dans le sous-projet" \
  || ko "8e .venv créé dans le sous-projet"
[ -z "$(git -C "$sub_only" status --porcelain)" ] && ok "8f cible git propre (sous-projet)" \
  || ko "8f cible git salie : $(git -C "$sub_only" status --porcelain)"

# 8g. fallback : un seul pyproject.toml dans le dépôt
printf 'verify-test-cmd: uv run pytest tests/test_a.py\n' > "$T/run-uv-fallback.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-fallback.md" \
  --dir "$sub_only" --out "$T/uv-fallback.log" 2>&1); rc=$?
eq "$rc" "0" "8g fallback pyproject unique -> code 0"
grep -qx "uv_project=$sub_only_abs/projA" "$T/uv-fallback.log" \
  && ok "8h fallback sélectionne l'unique pyproject" || ko "8h fallback [$out]"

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
printf '%s\n' 'uv run pytest alpha/tests/test_a.py' 'uv run pytest beta/tests/test_b.py' \
  > "$T/cmds-two-uv.txt"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --cmds-file "$T/cmds-two-uv.txt" \
  --dir "$sub_two" --out "$T/uv-two.log" 2>&1); rc=$?
eq "$rc" "0" "8i deux sous-projets uv -> code 0"
venv_a=$(sed -n 's/^uv_venv=//p' "$T/uv-two.log" | sed -n '1p')
venv_b=$(sed -n 's/^uv_venv=//p' "$T/uv-two.log" | sed -n '2p')
[ -n "$venv_a" ] && [ -n "$venv_b" ] && [ "$venv_a" != "$venv_b" ] \
  && ok "8j UV_PROJECT_ENVIRONMENT distincts par sous-projet" || ko "8j venv [$venv_a] [$venv_b]"
[ "${venv_a#"$sub_two"}" = "$venv_a" ] && [ "${venv_b#"$sub_two"}" = "$venv_b" ] \
  && ok "8k venv des deux sous-projets hors cible" || ko "8k venv hors cible [$venv_a] [$venv_b]"
frozen_a=$(sed -n 's/^uv_frozen=//p' "$T/uv-two.log" | sed -n '1p')
frozen_b=$(sed -n 's/^uv_frozen=//p' "$T/uv-two.log" | sed -n '2p')
eq "$frozen_a" "1" "8l UV_FROZEN=1 pour le sous-projet avec uv.lock"
eq "$frozen_b" "" "8m UV_FROZEN absent pour le sous-projet sans uv.lock"
grep -qx "uv_project=$sub_two_abs/alpha" "$T/uv-two.log" \
  && grep -qx "uv_project=$sub_two_abs/beta" "$T/uv-two.log" \
  && ok "8n UV_PROJECT résolu pour chaque sous-projet" || ko "8n UV_PROJECT [$out]"
[ -z "$(git -C "$sub_two" status --porcelain)" ] && ok "8o cible git propre (deux sous-projets)" \
  || ko "8o cible git salie : $(git -C "$sub_two" status --porcelain)"

# 8p–8s. options --project / --no-project explicites non surchargées
sub_explicit="$T/sub-explicit"
mkdir -p "$sub_explicit/projX/tests"
git -C "$sub_explicit" init -q
git -C "$sub_explicit" config user.email t@t.t
git -C "$sub_explicit" config user.name t
printf '[project]\nname = "x"\n' > "$sub_explicit/projX/pyproject.toml"
git -C "$sub_explicit" add -A && git -C "$sub_explicit" commit -qm init
printf '%s\n' 'uv run --project projX pytest projX/tests/test_a.py' \
  'uv run --no-project pytest' > "$T/cmds-uv-explicit.txt"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --cmds-file "$T/cmds-uv-explicit.txt" \
  --dir "$sub_explicit" --out "$T/uv-explicit.log" 2>&1); rc=$?
eq "$rc" "0" "8p --project et --no-project explicites -> code 0"
eq "$(grep -c '^uv_project=$' "$T/uv-explicit.log")" "2" \
  "8q aucun UV_PROJECT injecté avec option explicite"
grep -q '^uv_args=.*--project projX' "$T/uv-explicit.log" \
  && ok "8r --project conservé tel quel" || ko "8r --project modifié [$out]"
grep -q '^uv_args=.*--no-project' "$T/uv-explicit.log" \
  && ok "8s --no-project conservé tel quel" || ko "8s --no-project modifié [$out]"

# 8t–8v. ambiguïté : chemins dans deux sous-projets différents
sub_amb="$T/sub-amb"
mkdir -p "$sub_amb/gamma/tests" "$sub_amb/delta/tests"
git -C "$sub_amb" init -q
git -C "$sub_amb" config user.email t@t.t
git -C "$sub_amb" config user.name t
printf '[project]\nname = "gamma"\n' > "$sub_amb/gamma/pyproject.toml"
printf '[project]\nname = "delta"\n' > "$sub_amb/delta/pyproject.toml"
git -C "$sub_amb" add -A && git -C "$sub_amb" commit -qm init
printf 'verify-test-cmd: uv run pytest gamma/tests/test_g.py delta/tests/test_d.py\n' \
  > "$T/run-uv-amb.md"
out=$(VERIFY_RAW_TESTS_BIN="$probe_bin" bash "$S" run --prompt "$T/run-uv-amb.md" \
  --dir "$sub_amb" --out "$T/uv-amb.log" 2>&1); rc=$?
eq "$rc" "0" "8t cas ambigu -> code 0 (commande laissée telle quelle)"
grep -q 'plusieurs sous-projets possibles' "$T/uv-amb.log" \
  && ok "8u ambiguïté signalée explicitement" || ko "8u ambiguïté silencieuse"
grep -qx 'uv_project=' "$T/uv-amb.log" \
  && ok "8v aucun sous-projet deviné en cas d'ambiguïté" || ko "8v UV_PROJECT imposé [$out]"

for c in 'uv run --project sub pytest' 'uv run --project=sub pytest' \
         'uv run --no-project pytest'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "0" "8w ALLOWED [$c]"
done
for c in 'uv run --project /tmp pytest' 'uv run --project=/tmp pytest' \
         'uv run --project ../x pytest' 'uv run --no-project=evil pytest'; do
  out=$(bash "$S" validate-cmd "$c"); rc=$?
  eq "$rc" "1" "8x BLOCKED [$c]"
done

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
