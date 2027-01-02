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

# --- 8. Flutter : info/warning non bloquants (--no-fatal-infos --no-fatal-warnings) ---
repo6="$T/flutter-lint"; mkdir -p "$repo6/lib"
mkrepo "$repo6"
printf 'name: test\n' > "$repo6/pubspec.yaml"
printf 'void main() {}\n' > "$repo6/lib/main.dart"
mkisa "$T/flutter-lint.md" "lib/main.dart"
git -C "$repo6" add -A && git -C "$repo6" commit -qm init
cat > "$T/bin/flutter" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FLUTTER_LOG:?}"
case "$*" in
  *"analyze "*)
    printf '   info • un détail sans gravité • lib/main.dart:1:1 • unnecessary_import\n'
    printf 'warning • un avertissement non bloquant • lib/main.dart:2:2 • dead_code\n'
    printf '2 issues found.\n'
    exit 0
    ;;
esac
exit 0
EOF
chmod +x "$T/bin/flutter"
FLUTTER_LOG="$T/flutter-lint.log" FLUTTER_BIN="$T/bin/flutter" GITLEAKS_BIN=/bin/true \
  bash "$M" --repo "$repo6" --isa "$T/flutter-lint.md" --feature F0 --base main \
  --out "$T/flutter-lint-report.md" --json "$T/flutter-lint-report.json" >/dev/null; rc=$?
eq "$rc" "0" "8a Flutter avec infos/warnings seuls -> code 0"
jq -e '.static.status=="PASS"' "$T/flutter-lint-report.json" >/dev/null \
  && ok "8b analyse statique reste PASS (rien de fatal)" || ko "8b static non PASS"
grep -q -- '--no-fatal-infos' "$T/flutter-lint.log" && grep -q -- '--no-fatal-warnings' "$T/flutter-lint.log" \
  && ok "8c flutter analyze appelé avec --no-fatal-infos --no-fatal-warnings" \
  || ko "8c flags --no-fatal-* absents de l'appel"
grep -q 'un détail sans gravité' "$T/flutter-lint-report.md" && grep -q 'un avertissement non bloquant' "$T/flutter-lint-report.md" \
  && ok "8d infos/warnings listés dans le rapport" || ko "8d infos/warnings absents du rapport"
jq -e '.static.detail | contains("non bloquant")' "$T/flutter-lint-report.json" >/dev/null \
  && ok "8e détail JSON mentionne les non-bloquants" || ko "8e détail JSON"

# --- 9. Flutter : une vraie erreur reste bloquante même avec --no-fatal-* ---
cat > "$T/bin/flutter" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FLUTTER_LOG:?}"
case "$*" in
  *"analyze "*)
    printf '  error • erreur réelle • lib/main.dart:3:3 • undefined_identifier\n'
    exit 1
    ;;
esac
exit 0
EOF
chmod +x "$T/bin/flutter"
FLUTTER_LOG="$T/flutter-err.log" FLUTTER_BIN="$T/bin/flutter" GITLEAKS_BIN=/bin/true \
  bash "$M" --repo "$repo6" --isa "$T/flutter-lint.md" --feature F0 --base main \
  --out "$T/flutter-err-report.md" --json "$T/flutter-err-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "9a --allow-fail -> code 0"
jq -e '.static.status=="FAIL"' "$T/flutter-err-report.json" >/dev/null \
  && ok "9b une vraie erreur reste FAIL malgré --no-fatal-infos/--no-fatal-warnings" || ko "9b static devrait rester FAIL"

# --- 10. Preuves : nom de fichier sans chemin, une seule correspondance -> PASS ---
repo7="$T/basename-unique"; mkdir -p "$repo7/lib/core/route"
mkrepo "$repo7"
printf 'void main() {}\n' > "$repo7/lib/core/route/route.dart"
mkisa "$T/basename-unique.md" "route.dart"
git -C "$repo7" add -A && git -C "$repo7" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo7" --isa "$T/basename-unique.md" --feature F0 \
  --base main --out "$T/basename-unique-report.md" --json "$T/basename-unique-report.json" >/dev/null; rc=$?
eq "$rc" "0" "10a nom unique -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0' "$T/basename-unique-report.json" >/dev/null \
  && ok "10b nom de fichier sans chemin résolu -> PASS" || ko "10b preuve basename unique"
grep -q 'résolu : route.dart -> lib/core/route/route.dart' "$T/basename-unique-report.md" \
  && ok "10c chemin résolu noté dans le rapport" || ko "10c note de résolution absente"

# --- 11. Preuves : nom de fichier sans chemin, plusieurs correspondances -> FAIL ---
repo8="$T/basename-ambiguous"; mkdir -p "$repo8/lib/a" "$repo8/lib/b"
mkrepo "$repo8"
printf 'name: test\n' > "$repo8/pubspec.yaml"
printf 'void main() {}\n' > "$repo8/lib/a/util.dart"
printf 'void main() {}\n' > "$repo8/lib/b/util.dart"
mkisa "$T/basename-ambiguous.md" "util.dart"
git -C "$repo8" add -A && git -C "$repo8" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo8" --isa "$T/basename-ambiguous.md" --feature F0 \
  --base main --out "$T/basename-ambiguous-report.md" --json "$T/basename-ambiguous-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "11a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/basename-ambiguous-report.json" >/dev/null \
  && ok "11b nom ambigu -> FAIL" || ko "11b preuve ambiguë"
grep -q 'ambigu : util.dart' "$T/basename-ambiguous-report.md" \
  && ok "11c ambiguïté notée dans le rapport" || ko "11c note d'ambiguïté absente"

# --- 12. Preuves : nom de fichier sans chemin, aucune correspondance -> FAIL ---
repo9="$T/basename-absent"; mkdir -p "$repo9/lib"
mkrepo "$repo9"
printf 'name: test\n' > "$repo9/pubspec.yaml"
printf 'void main() {}\n' > "$repo9/lib/main.dart"
mkisa "$T/basename-absent.md" "introuvable.dart"
git -C "$repo9" add -A && git -C "$repo9" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo9" --isa "$T/basename-absent.md" --feature F0 \
  --base main --out "$T/basename-absent-report.md" --json "$T/basename-absent-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "12a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/basename-absent-report.json" >/dev/null \
  && ok "12b nom absent -> FAIL" || ko "12b preuve absente"
grep -q 'absent : introuvable.dart (aucune correspondance' "$T/basename-absent-report.md" \
  && ok "12c absence notée dans le rapport" || ko "12c note d'absence manquante"

# --- 13. Preuves : chemin complet fourni mais fichier absent à cet emplacement exact
#         (même si le même nom de base existe ailleurs) -> FAIL, pas de repli basename ---
repo10="$T/exactpath-strict"; mkdir -p "$repo10/lib/core/route"
mkrepo "$repo10"
printf 'name: test\n' > "$repo10/pubspec.yaml"
printf 'void main() {}\n' > "$repo10/lib/core/route/route.dart"
mkisa "$T/exactpath-strict.md" "lib/other/route.dart"
git -C "$repo10" add -A && git -C "$repo10" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo10" --isa "$T/exactpath-strict.md" --feature F0 \
  --base main --out "$T/exactpath-strict-report.md" --json "$T/exactpath-strict-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "13a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/exactpath-strict-report.json" >/dev/null \
  && ok "13b chemin exact absent -> FAIL (pas de repli basename)" || ko "13b chemin exact devrait rester strict"

# --- 14. Preuves : fichier et SHA introuvables dans la cible, trouvés dans un dépôt annexe ---
tgt="$T/multi-target"; mkdir -p "$tgt"; mkrepo "$tgt"
printf 'backend\n' > "$tgt/README.md"
git -C "$tgt" add -A && git -C "$tgt" commit -qm init
origin="$T/multi-origin.git"; git init -q --bare -b main "$origin"
src="$T/multi-src"; mkdir -p "$src/android" "$src/lib/core/route"; mkrepo "$src"
printf 'org.gradle.jvmargs=-Xmx4g\n' > "$src/android/gradle.properties"
printf 'void main() {}\n' > "$src/lib/core/route/route.dart"
git -C "$src" add -A && git -C "$src" commit -qm base
git -C "$src" remote add origin "$origin" && git -C "$src" push -q origin main
git -C "$src" checkout -q -b integration/x
printf 'x\n' > "$src/lib/feature.dart"
git -C "$src" add -A && git -C "$src" commit -qm feature
feat_sha=$(git -C "$src" rev-parse --short HEAD)
git -C "$src" push -q origin integration/x
extra="$T/multi-extra"; git clone -q "$origin" "$extra"
cat > "$T/multi.md" <<EOF
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: lib/core/route/route.dart]
- [ ] ISC-2: deux. [preuve: gradle.properties]
- [ ] ISC-3: trois. tests verts au SHA $feat_sha [preuve: README.md]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$tgt" --isa "$T/multi.md" --feature F0 \
  --base main --out "$T/multi-no-extra.md" --json "$T/multi-no-extra.json" --allow-fail >/dev/null
jq -e '.evidence.status=="FAIL" and .evidence.missing==2 and .evidence.unanchored==1' "$T/multi-no-extra.json" >/dev/null \
  && ok "14a sans --extra-repo : 2 fichiers absents + 1 SHA non ancré -> FAIL" || ko "14a sans extra devrait échouer"
GITLEAKS_BIN=/bin/true bash "$M" --repo "$tgt" --isa "$T/multi.md" --feature F0 \
  --base main --out "$T/multi-extra.md" --json "$T/multi-extra.json" --extra-repo "$extra" >/dev/null; rc=$?
eq "$rc" "0" "14b avec --extra-repo -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0 and .evidence.unanchored==0' "$T/multi-extra.json" >/dev/null \
  && ok "14c preuves trouvées dans le dépôt annexe (chemin, nom seul, SHA d'une branche distante)" || ko "14c extra"
grep -q 'résolu dans dépôt annexe : lib/core/route/route.dart -> multi-extra:lib/core/route/route.dart' "$T/multi-extra.md" \
  && ok "14d rapport nomme le dépôt annexe" || ko "14d rapport"

# --- 15. Preuves : absente aussi des dépôts annexes -> FAIL ---
cat > "$T/multi-missing.md" <<EOF
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: lib/nope/missing.dart]
- [ ] ISC-2: deux. au SHA deadbee1 [preuve: README.md]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$tgt" --isa "$T/multi-missing.md" --feature F0 \
  --base main --out "$T/multi-missing-r.md" --json "$T/multi-missing-r.json" --extra-repo "$extra" --extra-repo "$T/inexistant" >/dev/null; rc=$?
eq "$rc" "1" "15a introuvable partout -> code 1"
jq -e '.evidence.status=="FAIL" and .evidence.missing==1 and .evidence.unanchored==1' "$T/multi-missing-r.json" >/dev/null \
  && ok "15b fichier absent et SHA inconnu restent des FAIL" || ko "15b"

# --- 16. Preuves (mode global, sans --feature) : borne de fin d'extension ---
# Une preuve `.jsonl` présente ne doit pas être tronquée en `.json` absent ; les
# extensions plus longues (`.tsx` vs `.ts`, `.jsx` vs `.js`) restent reconnues.
repo11="$T/global-ext"; mkdir -p "$repo11/data" "$repo11/app" "$repo11/web"
mkrepo "$repo11"
printf '{"k":1}\n' > "$repo11/data/report.json"
printf '{"k":2}\n' > "$repo11/data/events.jsonl"
printf 'print("ok")\n' > "$repo11/app/main.py"
printf 'export const x = 1;\n' > "$repo11/web/comp.ts"
printf 'export const y = 2;\n' > "$repo11/web/view.tsx"
git -C "$repo11" add -A && git -C "$repo11" commit -qm init
cat > "$T/global-ext.md" <<EOF
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: data/events.jsonl]
- [ ] ISC-2: deux. [preuve: data/report.json]
- [ ] ISC-3: trois. [preuve: app/main.py]
- [ ] ISC-4: quatre. [preuve: web/comp.ts]
- [ ] ISC-5: cinq. [preuve: web/view.tsx]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo11" --isa "$T/global-ext.md" \
  --base main --out "$T/global-ext-report.md" --json "$T/global-ext-report.json" >/dev/null; rc=$?
eq "$rc" "0" "16a mode global, extensions bornées -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0' "$T/global-ext-report.json" >/dev/null \
  && ok "16b .jsonl présent ne produit pas de .json absent" || ko "16b .jsonl tronqué en .json"
jq -e '.evidence.total==4' "$T/global-ext-report.json" >/dev/null \
  && ok "16c seuls .json/.py/.ts/.tsx réels sont extraits (4 fichiers)" || ko "16c total preuves inattendu"
grep -q 'data/events.json (aucune correspondance\|data/events.json$' "$T/global-ext-report.md" \
  && ko "16d .jsonl signalé à tort comme .json absent" || ok "16d aucun faux absent .json"

# --- 17. Preuves (mode global) : un vrai .json absent reste signalé FAIL ---
cat > "$T/global-missing.md" <<EOF
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: data/report.json]
- [ ] ISC-2: deux. [preuve: data/ghost.json]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo11" --isa "$T/global-missing.md" \
  --base main --out "$T/global-missing-report.md" --json "$T/global-missing-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "17a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing==1' "$T/global-missing-report.json" >/dev/null \
  && ok "17b vrai .json absent -> FAIL (missing 1)" || ko "17b vrai absent non signalé"

# --- 18. Preuves : nom court présent à côté de l'ISA et ailleurs -> dossier de l'ISA prioritaire ---
repo12="$T/isa-dir-priority"; mkdir -p "$repo12/specs/sub" "$repo12/lib/other"
mkrepo "$repo12"
printf 'void main() {}\n' > "$repo12/specs/sub/sibling.dart"
printf 'void main() {}\n' > "$repo12/lib/other/sibling.dart"
mkisa "$repo12/specs/sub/feature.md" "sibling.dart"
git -C "$repo12" add -A && git -C "$repo12" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo12" --isa "$repo12/specs/sub/feature.md" --feature F0 \
  --base main --out "$T/isa-dir-priority-report.md" --json "$T/isa-dir-priority-report.json" >/dev/null; rc=$?
eq "$rc" "0" "18a nom présent près de l'ISA -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0' "$T/isa-dir-priority-report.json" >/dev/null \
  && ok "18b nom résolu dans le dossier de l'ISA -> PASS" || ko "18b preuve voisine de l'ISA"
grep -q 'ambigu : sibling.dart' "$T/isa-dir-priority-report.md" \
  && ko "18c ambiguïté signalée à tort" || ok "18c pas d'ambiguïté quand le voisin de l'ISA existe"
grep -q 'résolu.*: sibling.dart -> specs/sub/sibling.dart' "$T/isa-dir-priority-report.md" \
  && ok "18d note de résolution vers le dossier de l'ISA" || ko "18d note de résolution absente"

# --- 19. Preuves : nom absent du dossier de l'ISA mais présent ailleurs deux fois -> ambigu ---
repo13="$T/isa-dir-other-ambiguous"; mkdir -p "$repo13/specs/sub" "$repo13/lib/a" "$repo13/lib/b"
mkrepo "$repo13"
printf 'void main() {}\n' > "$repo13/lib/a/helper.dart"
printf 'void main() {}\n' > "$repo13/lib/b/helper.dart"
mkisa "$repo13/specs/sub/feature.md" "helper.dart"
git -C "$repo13" add -A && git -C "$repo13" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo13" --isa "$repo13/specs/sub/feature.md" --feature F0 \
  --base main --out "$T/isa-dir-other-ambiguous-report.md" --json "$T/isa-dir-other-ambiguous-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "19a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/isa-dir-other-ambiguous-report.json" >/dev/null \
  && ok "19b nom absent du dossier de l'ISA et ambigu -> FAIL" || ko "19b preuve ambiguë hors dossier ISA"
grep -q 'ambigu : helper.dart' "$T/isa-dir-other-ambiguous-report.md" \
  && ok "19c ambiguïté notée dans le rapport" || ko "19c note d'ambiguïté absente"

# --- 20. Preuves : nom court présent dans le dossier de l'ISA ET ailleurs -> PASS avec priorité ISA ---
repo20="$T/isa-dir-present-elsewhere"; mkdir -p "$repo20/specs/sub" "$repo20/lib/other"
mkrepo "$repo20"
printf 'void main() {}\n' > "$repo20/specs/sub/sibling.dart"
printf 'void main() {}\n' > "$repo20/lib/other/sibling.dart"
mkisa "$repo20/specs/sub/feature.md" "sibling.dart"
git -C "$repo20" add -A && git -C "$repo20" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo20" --isa "$repo20/specs/sub/feature.md" --feature F0 \
  --base main --out "$T/isa-dir-present-elsewhere-report.md" --json "$T/isa-dir-present-elsewhere-report.json" >/dev/null; rc=$?
eq "$rc" "0" "20a code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0' "$T/isa-dir-present-elsewhere-report.json" >/dev/null \
  && ok "20b PASS missing==0" || ko "20b preuve PASS"
grep -q 'ambigu : sibling.dart' "$T/isa-dir-present-elsewhere-report.md" && ko "20c pas d'ambiguïté signalée" || ok "20c pas d'ambiguïté"
grep -q 'résolu.*sibling.dart -> specs/sub/sibling.dart' "$T/isa-dir-present-elsewhere-report.md" \
  && ok "20d note résolution vers dossier ISA" || ko "20d note résolution absente"

# --- 21. Preuves : nom court absent du dossier de l'ISA mais présent ailleurs deux fois -> ambigu ---
repo21="$T/isa-dir-absent-other-ambiguous"; mkdir -p "$repo21/specs/sub" "$repo21/lib/a" "$repo21/lib/b"
mkrepo "$repo21"
printf 'void main() {}\n' > "$repo21/lib/a/other.dart"
printf 'void main() {}\n' > "$repo21/lib/b/other.dart"
mkisa "$repo21/specs/sub/feature.md" "other.dart"
git -C "$repo21" add -A && git -C "$repo21" commit -qm init
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo21" --isa "$repo21/specs/sub/feature.md" --feature F0 \
  --base main --out "$T/isa-dir-absent-other-ambiguous-report.md" --json "$T/isa-dir-absent-other-ambiguous-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "21a --allow-fail -> code 0"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/isa-dir-absent-other-ambiguous-report.json" >/dev/null \
  && ok "21b FAIL missing>=1" || ko "21b preuve FAIL"
grep -q 'ambigu : other.dart' "$T/isa-dir-absent-other-ambiguous-report.md" \
  && ok "21c ambiguïté notée dans le rapport" || ko "21c note d'ambiguïté absente"

# --- 22. « uv run --directory <d> pytest <chemin> » : le chemin se lit depuis <d>, et seulement ainsi ---
repo22="$T/uv-dir"; mkdir -p "$repo22/svc/tests" "$repo22/autre/tests"
mkrepo "$repo22"
printf 'def test_ok(): pass\n' > "$repo22/svc/tests/test_a.py"
printf 'def test_ok(): pass\n' > "$repo22/autre/tests/test_b.py"
git -C "$repo22" add -A && git -C "$repo22" commit -qm init
uv_case() { # $1=texte de preuve $2=code attendu $3=libellé
  mkisa "$T/uv.md" "$1"
  GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo22" --isa "$T/uv.md" --feature F0 \
    --base main --out "$T/uv-report.md" >/dev/null 2>&1; eq "$?" "$2" "$3"
}
uv_case "uv run --directory svc pytest tests/test_a.py" 0 "22a fichier présent sous --directory"
grep -q 'résolu (uv --directory) : tests/test_a.py -> svc/tests/test_a.py' "$T/uv-report.md" \
  && ok "22b résolution notée" || ko "22b note absente"
uv_case "uv run --directory=svc pytest tests/test_a.py" 0 "22c forme --directory="
uv_case "uv run --directory svc pytest tests/test_absent.py" 1 "22d fichier absent : toujours refusé"
uv_case "uv run --directory svc pytest tests/test_b.py" 1 "22e présent dans un autre dossier : refusé"
uv_case "uv run pytest tests/test_a.py" 1 "22f sans --directory : refusé"
uv_case "uv run --directory autre/../svc pytest tests/test_a.py" 1 "22g dossier avec .. : refusé"

# --- 23. « cd <d> && … <chemin> » : lu depuis <d>, quel que soit son nom, racine en repli ---
mkdir -p "$repo22/un/deux/tests"
printf 'def test_ok(): pass\n' > "$repo22/un/deux/tests/test_c.py"
printf 'def test_ok(): pass\n' > "$repo22/racine.py"
mkdir -p "$repo22/outils"; printf 'x = 1\n' > "$repo22/outils/r.py"
git -C "$repo22" add -A && git -C "$repo22" commit -qm plus
uv_case "cd svc && uv run pytest tests/test_a.py -q -> 1 passed" 0 "23a fichier présent sous le dossier du cd"
grep -q 'résolu (cd) : tests/test_a.py -> svc/tests/test_a.py' "$T/uv-report.md" \
  && ok "23b résolution notée" || ko "23b note absente"
uv_case "cd un/deux && pytest tests/test_c.py::test_ok" 0 "23c autre nom, dossier imbriqué, test nommé"
uv_case "cd svc && pytest -q ; pytest tests/test_a.py, puis fin" 0 "23d seconde commande, même dossier"
uv_case "cd svc && pytest outils/r.py" 0 "23e repli sur la racine"
uv_case "cd svc && pytest tests/test_absent.py" 1 "23f fichier absent : toujours refusé"
uv_case "cd svc && pytest tests/test_b.py" 1 "23g présent dans un autre dossier : refusé"
uv_case "cd svc && pytest ; cd autre && pytest tests/test_a.py" 1 "23h le cd suivant remplace le premier : refusé"
uv_case "pytest tests/test_a.py ; cd svc && pytest" 1 "23i chemin avant le cd : refusé"
uv_case "cd autre/../svc && pytest tests/test_a.py" 1 "23j dossier avec .. : refusé"
uv_case "abcd svc && pytest tests/test_a.py" 1 "23k « cd » en fin de mot : refusé"

# --- 24. Chemin sous /tmp/ : signalé hors dépôt, sans bloquer ; un tmp/ relatif reste vérifié ---
uv_case "worker lancé par /tmp/essai/heure.py, code 0" 0 "24a script sous /tmp : non bloquant"
grep -q 'hors dépôt, à juger : /tmp/essai/heure.py' "$T/uv-report.md" \
  && grep -q '0 absent(s), 0 SHA non ancré(s), 1 hors dépôt' "$T/uv-report.md" \
  && ok "24b signalé et compté" || ko "24b signalement absent"
uv_case "script tmp/essai/heure.py du dépôt" 1 "24c tmp/ relatif absent : refusé"
uv_case "script /tmp/essai/heure.py puis tmp/essai/heure.py" 1 "24d cité aussi en relatif : refusé"
uv_case "script /tmp/../lib/fantome.py" 1 "24e /tmp avec .. : refusé"
uv_case "script /opt/essai/heure.py" 1 "24f autre dossier absolu : refusé"
uv_case "script svc/tmp/heure.py" 1 "24g dossier tmp du dépôt, fichier absent : refusé"

mkisa "$T/grande.md" "script /tmp/essai/heure.py ; cd svc && pytest tests/test_a.py"
for _ in $(seq 6000); do printf 'Ligne de remplissage qui dépasse la taille d un tube, sans preuve citée.\n'; done >> "$T/grande.md"
for i in 1 2 3; do
  GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo22" --isa "$T/grande.md" --base main --out "$T/grande-report.md" >/dev/null 2>&1
  eq "$?" "0" "24h grande ISA entière, essai $i"
done

# --- 25. Commit hors historique : accepté seulement s'il est dans une PR fusionnée du même dépôt ---
P="$HERE/../merged-pr-commits.sh"
git -C "$repo22" checkout -q -b travail
printf 'y = 1\n' > "$repo22/y.py"; git -C "$repo22" add -A; git -C "$repo22" commit -qm squashe
squashed=$(git -C "$repo22" rev-parse HEAD)
printf 'y = 2\n' > "$repo22/y.py"; git -C "$repo22" commit -qam "jamais fusionné"
open_pr=$(git -C "$repo22" rev-parse HEAD)
printf 'y = 3\n' > "$repo22/y.py"; git -C "$repo22" commit -qam "autre dépôt"
foreign=$(git -C "$repo22" rev-parse HEAD)
git -C "$repo22" checkout -q main
invented=deadbeefdeadbeefdeadbeefdeadbeefdeadbeef
cat > "$T/gh" <<EOF
#!/usr/bin/env bash
[ "\$1" = api ] || exit 1
[ -z "\${GH_PANNE:-}" ] || exit 1
pr() { printf '[{"number":%s,"merged_at":%s,"base":{"repo":{"full_name":"%s"}}}]' "\$1" "\$2" "\$3"; }
case "\$2" in
  repos/moi/depot/commits/$squashed/pulls) pr 7 '"2026-01-01T00:00:00Z"' Moi/Depot ;;
  repos/moi/depot/commits/$open_pr/pulls) pr 8 null moi/depot ;;
  repos/moi/depot/commits/$foreign/pulls) pr 9 '"2026-01-01T00:00:00Z"' moi/autre ;;
  repos/moi/depot/commits/*)
    c=\${2##*/}
    for s in $squashed $open_pr $foreign; do case "\$s" in "\$c"*) echo "\$s"; exit 0 ;; esac; done
    exit 1 ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$T/gh"
sha_case() { # $1=sha cité $2=code attendu $3=libellé [$4=panne]
  mkisa "$T/sha.md" "README du commit $1"
  GH_PANNE=${4-} GH_BIN="$T/gh" bash "$P" --repo "$repo22" --slug moi/depot --isa "$T/sha.md" --out "$T/merged.txt" >/dev/null \
    || ko "$3 (recherche en erreur)"
  GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo22" --isa "$T/sha.md" --base main \
    --merged-commits "$T/merged.txt" --out "$T/sha-report.md" >/dev/null 2>&1; eq "$?" "$2" "$3"
}
sha_case "$squashed" 0 "25a commit d'une PR fusionnée"
grep -q "SHA $squashed dans la PR fusionnée #7" "$T/sha-report.md" && ok "25b PR notée" || ko "25b note absente"
sha_case "${squashed:0:8}" 0 "25c même commit, SHA court"
sha_case "$(git -C "$repo22" rev-parse HEAD)" 0 "25d commit de l'historique"
[ ! -s "$T/merged.txt" ] && ok "25e commit de l'historique : aucune recherche" || ko "25e recherche inutile"
sha_case "$open_pr" 1 "25f PR non fusionnée : refusé"
sha_case "$foreign" 1 "25g PR d'un autre dépôt : refusé"
sha_case "$invented" 1 "25h commit inventé : refusé"
grep -q "SHA non ancré : $invented" "$T/sha-report.md" && ok "25i refus nommé dans le rapport" || ko "25i refus muet"
sha_case "$squashed" 1 "25j API en panne : refusé" oui
mkisa "$T/sha.md" "README du commit $squashed"
GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo22" --isa "$T/sha.md" --base main --out "$T/sha-report.md" >/dev/null 2>&1
eq "$?" "1" "25k sans liste de PR fusionnées : refusé"

# --- 26. Plafond de test réglable (défaut 45 min, borné 110) et BLOCK explicite si coupé ---
# Plus de « timeout 900 » codé en dur dans le script.
if grep -q 'timeout 900' "$M"; then ko "26a timeout 900 codé en dur encore présent"; else ok "26a plus de timeout 900 codé en dur"; fi
# Borne : 111 min (> timeout du job 110), 0 et non-numérique refusés avant tout contrôle.
for bad in 111 0 abc; do
  err=$(GITLEAKS_BIN=/bin/true bash "$M" --repo "$repo6" --isa "$T/flutter-lint.md" --feature F0 \
    --base main --out "$T/badcap.md" --raw-test-timeout-min "$bad" 2>&1 >/dev/null); rc=$?
  if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q '1 à 110'; then
    ok "26b plafond invalide refusé (borné au timeout du job) : $bad"
  else
    ko "26b plafond invalide accepté ou message muet : $bad (rc=$rc, err=$err)"
  fi
done
# Coupure simulée : flutter test sort avec le code 124 de `timeout`.
cat > "$T/bin/flutter" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FLUTTER_LOG:?}"
case "$*" in
  "pub get") exit 0 ;;
  "test") exit 124 ;;
  analyze\ *) exit 0 ;;
esac
exit 0
EOF
chmod +x "$T/bin/flutter"
FLUTTER_LOG="$T/flutter-cut.log" FLUTTER_BIN="$T/bin/flutter" GITLEAKS_BIN=/bin/true \
  bash "$M" --repo "$repo6" --isa "$T/flutter-lint.md" --feature F0 --base main \
  --out "$T/cut-report.md" --json "$T/cut-report.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "26c --allow-fail -> code 0 malgré la coupure"
jq -e '.tests.status=="FAIL"' "$T/cut-report.json" >/dev/null \
  && ok "26d test coupé -> FAIL (jamais PASS)" || ko "26d test coupé devrait être FAIL"
jq -e '.tests.detail | contains("test coupé au plafond de 45 min")' "$T/cut-report.json" >/dev/null \
  && ok "26e défaut 45 min nommé dans le détail" || ko "26e détail sans le plafond par défaut (45 min)"
grep -q 'test coupé au plafond de 45 min' "$T/cut-report.md" \
  && ok "26f plafond nommé dans le rapport" || ko "26f plafond absent du rapport"
# Valeur explicite : le détail suit le réglage.
FLUTTER_LOG="$T/flutter-cut20.log" FLUTTER_BIN="$T/bin/flutter" GITLEAKS_BIN=/bin/true \
  bash "$M" --repo "$repo6" --isa "$T/flutter-lint.md" --feature F0 --base main \
  --out "$T/cut20-report.md" --json "$T/cut20-report.json" --allow-fail \
  --raw-test-timeout-min 20 >/dev/null; rc=$?
eq "$rc" "0" "26g plafond explicite accepté"
jq -e '.tests.detail | contains("test coupé au plafond de 20 min")' "$T/cut20-report.json" >/dev/null \
  && ok "26h le détail suit le plafond réglé (20 min)" || ko "26h détail sans le plafond réglé"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
