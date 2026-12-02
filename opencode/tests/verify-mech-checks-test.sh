#!/usr/bin/env bash
# Tests de opencode/verify-mech-checks.sh : tests/analyse/goldens/preuves/
# secrets sur une copie, sans jamais modifier la cible ni régénérer un golden.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
M="$HERE/../verify-mech-checks.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

mkisa() { # $1=chemin $2=chemin de preuve
  cat > "$1" <<EOF
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: $2]
- [ ] ISC-2: deux. [preuve: $2]
- [ ] ISC-3: trois. [preuve: $2]

## Anti-claims

- Anti: test.
EOF
}

mkrepo() { # $1=dir
  git -C "$1" init -q
  git -C "$1" config user.email t@t.t
  git -C "$1" config user.name t
  git -C "$1" checkout -q -b main
}

# --- 1. dépôt PHP sain : tests + analyse + preuve PASS, goldens SKIP ---
repo="$T/php"; mkdir -p "$repo/app"
mkrepo "$repo"
printf '{"name":"test"}\n' > "$repo/composer.json"
printf '<?php\necho "ok";\n' > "$repo/app/Foo.php"
mkisa "$T/php.md" "app/Foo.php"
git -C "$repo" add -A && git -C "$repo" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo" --isa "$T/php.md" --feature F0 \
  --base main --out "$T/php-report.md" --json "$T/php-report.json" >/dev/null; rc=$?
eq "$rc" "0" "1a dépôt PHP sain -> code 0"
jq -e '.tests.status=="PASS" and .static.status=="PASS" and .goldens.status=="SKIP"' "$T/php-report.json" >/dev/null \
  && ok "1b tests/analyse PASS, goldens SKIP" || ko "1b statuts PHP"
jq -e '.evidence.status=="PASS" and .evidence.total==1 and .evidence.missing==0' "$T/php-report.json" >/dev/null \
  && ok "1c preuve existante et ancrée" || ko "1c preuve"
jq -e '.secrets.status=="PASS"' "$T/php-report.json" >/dev/null \
  && ok "1d secrets PASS" || ko "1d secrets"
grep -q 'Aucun golden' "$T/php-report.md" && ok "1e rapport interdit la régénération" || ko "1e rapport"

# --- 2. erreur de syntaxe PHP -> tests et analyse FAIL ---
repo2="$T/php-bad"; mkdir -p "$repo2/app"
mkrepo "$repo2"
printf '{"name":"test"}\n' > "$repo2/composer.json"
printf '<?php\nfunction x( {\n' > "$repo2/app/Bad.php"
mkisa "$T/bad.md" "app/Bad.php"
git -C "$repo2" add -A && git -C "$repo2" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo2" --isa "$T/bad.md" --feature F0 \
  --base main --out "$T/bad-report.md" --json "$T/bad-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "2a --allow-fail -> code 0"
jq -e '.tests.status=="FAIL" and .static.status=="FAIL"' "$T/bad-report.json" >/dev/null \
  && ok "2b syntaxe invalide -> tests/analyse FAIL" || ko "2b statuts bad PHP"
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo2" --isa "$T/bad.md" --feature F0 \
  --base main --out "$T/bad2.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "2c sans --allow-fail -> code 1"

# --- 3. preuve absente -> FAIL et code 1 ---
repo3="$T/php-missing"; mkdir -p "$repo3/app"
mkrepo "$repo3"
printf '{"name":"test"}\n' > "$repo3/composer.json"
printf '<?php\necho "ok";\n' > "$repo3/app/Foo.php"
mkisa "$T/missing.md" "app/Missing.php"
git -C "$repo3" add -A && git -C "$repo3" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo3" --isa "$T/missing.md" --feature F0 \
  --base main --out "$T/missing-report.md" --json "$T/missing-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "3a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/missing-report.json" >/dev/null \
  && ok "3b preuve absente -> FAIL" || ko "3b preuve absente"
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo3" --isa "$T/missing.md" --feature F0 \
  --base main --out "$T/missing2.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "3c sans --allow-fail -> code 1"

# --- 4. Flutter : goldens relancés sans --update-goldens ---
repo4="$T/flutter"; mkdir -p "$repo4/test/goldens" "$repo4/lib"
mkrepo "$repo4"
printf 'name: test\n' > "$repo4/pubspec.yaml"
printf 'void main() {}\n' > "$repo4/lib/main.dart"
printf 'png\n' > "$repo4/test/goldens/foo.png"
mkisa "$T/flutter.md" "test/goldens/foo.png"
git -C "$repo4" add -A && git -C "$repo4" commit -qm init
mkdir -p "$T/bin"
cat > "$T/bin/flutter" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FLUTTER_LOG:?}"
exit 0
EOF
chmod +x "$T/bin/flutter"
FLUTTER_LOG="$T/flutter.log" FLUTTER_BIN="$T/bin/flutter" GITLEAKS_BIN=/bin/true \
  bash "$M" --repo "$repo4" --isa "$T/flutter.md" --feature F0 --base main \
  --out "$T/flutter-report.md" --json "$T/flutter-report.json" >/dev/null; rc=$?
eq "$rc" "0" "4a Flutter sain -> code 0"
jq -e '.tests.status=="PASS" and .static.status=="PASS" and .goldens.status=="PASS"' "$T/flutter-report.json" >/dev/null \
  && ok "4b tests/analyse/goldens PASS" || ko "4b statuts Flutter"
grep -q 'test test/goldens' "$T/flutter.log" && ok "4c goldens relancés" || ko "4c goldens non relancés"
grep -q -- '--update-goldens' "$T/flutter.log" && ko "4d --update-goldens interdit" || ok "4d aucun --update-goldens"

# --- 5. secret détecté -> FAIL et rouge sans --allow-fail ---
GITLEAKS_BIN=/bin/false bash "$M" --repo "$repo" --isa "$T/php.md" --feature F0 \
  --base main --out "$T/secret.md" --json "$T/secret.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "5a --allow-fail -> code 0"
jq -e '.secrets.status=="FAIL"' "$T/secret.json" >/dev/null && ok "5b secret -> FAIL" || ko "5b secret"
GITLEAKS_BIN=/bin/false bash "$M" --repo "$repo" --isa "$T/php.md" --feature F0 \
  --base main --out "$T/secret2.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "5c sans --allow-fail -> code 1"

# --- 6. type inconnu -> SKIP, pas de FAIL implicite ---
repo5="$T/unknown"; mkdir -p "$repo5"
mkrepo "$repo5"
printf 'hello\n' > "$repo5/README.md"
mkisa "$T/unknown.md" "README.md"
git -C "$repo5" add -A && git -C "$repo5" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo5" --isa "$T/unknown.md" --feature F0 \
  --base main --out "$T/unknown-report.md" --json "$T/unknown-report.json" >/dev/null; rc=$?
eq "$rc" "0" "6a type inconnu -> code 0"
jq -e '.tests.status=="SKIP" and .static.status=="SKIP" and .goldens.status=="SKIP"' "$T/unknown-report.json" >/dev/null \
  && ok "6b type inconnu -> SKIP" || ko "6b statuts inconnus"

# --- 7. la cible n'est pas modifiée (copie de travail) ---
before=$(git -C "$repo" status --porcelain)
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo" --isa "$T/php.md" --feature F0 \
  --base main --out "$T/nocopy.md" --no-copy >/dev/null
after=$(git -C "$repo" status --porcelain)
eq "$after" "$before" "7a --no-copy ne modifie pas la cible"
before=$(git -C "$repo" status --porcelain)
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo" --isa "$T/php.md" --feature F0 \
  --base main --out "$T/copy.md" >/dev/null
after=$(git -C "$repo" status --porcelain)
eq "$after" "$before" "7b la copie ne modifie pas la cible"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
