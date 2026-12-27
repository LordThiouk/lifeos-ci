#!/usr/bin/env bash
# Tests de opencode/isa-features.sh : découpe déterministe par feature, fusion
# des petites features, extraction des ISC/chemins/preuves, hash et filtre par
# diff, sans écriture dans le dépôt cible.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../isa-features.sh"
V="$HERE/../verify-verdict.sh"
DRIVER="$HERE/fixtures/isa-driver-lot.md"
BACKEND="$HERE/fixtures/isa-backend-lot.md"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# --- 1. liste Driver : 4 features, IDs et ISC attendus ---
out=$(bash "$S" list "$DRIVER")
n=$(printf '%s\n' "$out" | wc -l | tr -d ' ')
eq "$n" "4" "1a Driver -> 4 features"
ids=$(printf '%s\n' "$out" | cut -f1 | paste -sd, -)
eq "$ids" "F0,F1,F2,F3" "1b IDs Driver"
printf '%s\n' "$out" | grep -q '^F0	OTP / captures partagées	ISC-22,ISC-22.1,ISC-50,ISC-52,ISC-53' \
  && ok "1c F0 ISC exacts" || ko "1c F0 ISC"
printf '%s\n' "$out" | grep -q '^F1	.*	ISC-20.1,ISC-21,ISC-21.1,ISC-21.2,ISC-21.3,ISC-21.4,ISC-23,ISC-23.1' \
  && ok "1d F1 ISC exacts (retirés ignorés)" || ko "1d F1 ISC"

# --- 2. JSON valide et cohérent ---
json=$(bash "$S" list "$DRIVER" --json)
printf '%s' "$json" | jq -e '.features | length == 4' >/dev/null \
  && ok "2a JSON Driver valide" || ko "2a JSON Driver"
printf '%s' "$json" | jq -e '.features[] | select(.id=="F1") | (.iscs | index("ISC-10")) == null' >/dev/null \
  && ok "2b ISC retiré absent du JSON" || ko "2b ISC retiré présent"
printf '%s' "$json" | jq -e '.features[] | select(.id=="F2") | .files | index("test/data/controller/firebase_phone_auth_errors_test.dart")' >/dev/null \
  && ok "2c chemin de test extrait du Test Strategy" || ko "2c chemin de test"

# --- 3. Backend : F2.1 fusionnée dans F2, 8 groupes ---
out=$(bash "$S" list "$BACKEND")
n=$(printf '%s\n' "$out" | wc -l | tr -d ' ')
eq "$n" "8" "3a Backend -> 8 groupes"
printf '%s\n' "$out" | cut -f1 | grep -qx 'F2+F2.1' \
  && ok "3b F2.1 (<3 ISC) fusionnée avec F2" || ko "3b F2.1 non fusionnée"
printf '%s\n' "$out" | grep -q '^F2+F2.1	.*	ISC-7,ISC-8,ISC-9,ISC-10' \
  && ok "3c ISC de F2+F2.1" || ko "3c ISC de F2+F2.1"

# --- 4. Plusieurs petites features en tête -> fusion avec la suivante ---
cat > "$T/small.md" <<'EOF'
## Features
### F0 · petit 0
- [ ] ISC-1: a
### F1 · petit 1
- [ ] ISC-2: b
### F2 · gros
- [ ] ISC-3: c
- [ ] ISC-4: d
- [ ] ISC-5: e
EOF
out=$(bash "$S" list "$T/small.md" | cut -f1)
eq "$out" "F0+F1+F2" "4 petites features de tête fusionnées avec la suivante"

# --- 5. extract : seulement la feature demandée ---
ext=$(bash "$S" extract "$DRIVER" --feature F2)
printf '%s' "$ext" | grep -q 'ISC-60' && ok "5a extract F2 contient ISC-60" || ko "5a extract F2"
printf '%s' "$ext" | grep -q 'ISC-22' && ko "5b extract F2 contient F0" || ok "5b extract F2 sans F0"
printf '%s' "$ext" | grep -q '^### F2 · ' && ok "5c en-tête F2" || ko "5c en-tête F2"
ext=$(bash "$S" extract "$BACKEND" --feature F2.1)
printf '%s' "$ext" | grep -q 'ISC-10' && ok "5d extract F2.1 accepté" || ko "5d extract F2.1"
bash "$S" extract "$DRIVER" --feature F9 >/dev/null 2>&1; rc=$?
eq "$rc" "2" "5e feature absente -> code 2"
bash "$S" extract "$DRIVER" --feature X9 >/dev/null 2>&1; rc=$?
eq "$rc" "2" "5f feature invalide -> code 2"

# --- 6. files : chemins de la feature, pas ceux des voisines ---
files=$(bash "$S" files "$DRIVER" --feature F2)
printf '%s\n' "$files" | grep -qx 'test/data/controller/firebase_phone_auth_errors_test.dart' \
  && ok "6a test F2 présent" || ko "6a test F2 absent"
printf '%s\n' "$files" | grep -qx 'ios/Runner/Info.plist' && ok "6b Info.plist présent" || ko "6b Info.plist absent"
printf '%s\n' "$files" | grep -q 'test/core/camera/' && ko "6c chemin F1 fuit dans F2" || ok "6c pas de fuite F1"
files=$(bash "$S" files "$BACKEND" --feature F2+F2.1)
printf '%s\n' "$files" | grep -qx 'app/Services/OfferService.php' \
  && ok "6d chemin du Test Strategy backend" || ko "6d chemin backend absent"

# --- 7. evidence : uniquement les chemins des lignes preuve ---
ev=$(bash "$S" evidence "$DRIVER" --feature F2)
printf '%s\n' "$ev" | grep -qx 'route.dart' && ok "7a preuve route.dart" || ko "7a preuve route.dart"
printf '%s\n' "$ev" | grep -qx 'main' && ko "7b mot non-chemin extrait" || ok "7b pas de mot non-chemin"
printf '%s\n' "$ev" | grep -qx 'e.message' && ko "7c e.message extrait" || ok "7c pas de e.message"
ev=$(bash "$S" evidence "$BACKEND" --feature F7)
printf '%s\n' "$ev" | grep -qx 'docs/BUGS.md' && ok "7d preuve docs/BUGS.md" || ko "7d preuve docs/BUGS.md"

# --- 8. hash déterministe et sensible au contenu ---
repo="$T/repo"; mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.email t@t.t
git -C "$repo" config user.name t
mkdir -p "$repo/test/data/controller" "$repo/test/presentation/permissions" \
  "$repo/test/core/helper" "$repo/test/presentation/profile" "$repo/ios/Runner"
for f in test/data/controller/firebase_phone_auth_errors_test.dart \
         test/presentation/permissions/permission_banner_test.dart \
         test/core/helper/date_converter_test.dart \
         test/presentation/profile/settings_menu_test.dart; do
  printf 'contenu initial\n' > "$repo/$f"
done
printf 'x\n' > "$repo/ios/Runner/Info.plist"
printf 'x\n' > "$repo/gradle.properties"
git -C "$repo" add -A && git -C "$repo" commit -qm init
h1=$(bash "$S" hash "$DRIVER" --feature F2 --repo "$repo")
h1b=$(bash "$S" hash "$DRIVER" --feature F2 --repo "$repo")
eq "$h1" "$h1b" "8a hash stable"
empty_hash=$(printf '' | sha256sum | awk '{print $1}')
[ -n "$h1" ] && [ "$h1" != "$empty_hash" ] && ok "8a2 empreinte non vide sur une vraie feature" \
  || ko "8a2 empreinte vide"
hrel=$(cd "$T" && bash "$S" hash "$DRIVER" --feature F2 --repo repo)
eq "$hrel" "$h1" "8a3 --repo relatif == --repo absolu"
printf 'modifié\n' >> "$repo/test/data/controller/firebase_phone_auth_errors_test.dart"
h2=$(bash "$S" hash "$DRIVER" --feature F2 --repo "$repo")
[ "$h1" != "$h2" ] && ok "8b hash change avec le contenu" || ko "8b hash inchangé"
hrel2=$(cd "$T" && bash "$S" hash "$DRIVER" --feature F2 --repo repo)
[ "$h1" != "$hrel2" ] && ok "8b2 hash relatif change avec le contenu" || ko "8b2 hash relatif inchangé"
h3=$(bash "$S" hash "$BACKEND" --feature F2+F2.1 --repo "$repo")
[ "$h1" != "$h3" ] && ok "8c hash diffère entre features" || ko "8c hash identique"

# --- 8d-f. hash sensible à l'état coché des ISC de la feature (progress_by_id) ---
cp "$DRIVER" "$T/driver-progress.md"
h2b=$(bash "$S" hash "$T/driver-progress.md" --feature F2 --repo "$repo")
eq "$h2" "$h2b" "8d hash inchangé : copie identique, fichiers identiques"
sed -i 's/- \[x\] ISC-60:/- [ ] ISC-60:/' "$T/driver-progress.md"
h2c=$(bash "$S" hash "$T/driver-progress.md" --feature F2 --repo "$repo")
[ "$h2b" != "$h2c" ] && ok "8e case ISC-60 (F2) décochée -> hash change, fichiers inchangés" \
  || ko "8e hash inchangé malgré case togglée"
cp "$DRIVER" "$T/driver-progress2.md"
sed -i 's/- \[x\] ISC-22:/- [ ] ISC-22:/' "$T/driver-progress2.md"
h2d=$(bash "$S" hash "$T/driver-progress2.md" --feature F2 --repo "$repo")
eq "$h2b" "$h2d" "8f case ISC-22 (F0, pas F2) sans effet sur le hash de F2"

# --- 8g-8h. ISC en gras (**ISC-…**) reconnus et casse sensible ---
cat > "$T/bold-isa.md" <<'EOF'
## Features

### F1 · critères en gras

- [x] **ISC-1** — premier critère
- [ ] **ISC-2** — second critère
EOF
mkdir -p "$T/bold-repo"
git -C "$T/bold-repo" init -q
git -C "$T/bold-repo" config user.email t@t.t
git -C "$T/bold-repo" config user.name t
hb1=$(bash "$S" hash "$T/bold-isa.md" --feature F1 --repo "$T/bold-repo")
[ -n "$hb1" ] && [ "$hb1" != "$empty_hash" ] && ok "8g ISC en gras -> hash non vide" \
  || ko "8g hash vide malgré ISC en gras"
sed -i 's/- \[x\] \*\*ISC-1\*\*/- [ ] **ISC-1**/' "$T/bold-isa.md"
hb2=$(bash "$S" hash "$T/bold-isa.md" --feature F1 --repo "$T/bold-repo")
[ "$hb1" != "$hb2" ] && ok "8h case ISC en gras modifiée -> hash change" \
  || ko "8h hash inchangé malgré case grasse"

# --- 9. changed : vrai seulement si un fichier de la feature change ---
repo2="$T/repo2"; mkdir -p "$repo2"
git -C "$repo2" init -q
git -C "$repo2" config user.email t@t.t
git -C "$repo2" config user.name t
git -C "$repo2" checkout -q -b main
mkdir -p "$repo2/test/data/controller" "$repo2/test/core/camera" "$repo2/ios/Runner"
printf 'a\n' > "$repo2/test/data/controller/firebase_phone_auth_errors_test.dart"
printf 'b\n' > "$repo2/test/core/camera/profile_camera_test.dart"
printf 'c\n' > "$repo2/ios/Runner/Info.plist"
printf 'd\n' > "$repo2/gradle.properties"
git -C "$repo2" add -A && git -C "$repo2" commit -qm base
git -C "$repo2" checkout -q -b feat
printf 'a2\n' >> "$repo2/test/data/controller/firebase_phone_auth_errors_test.dart"
git -C "$repo2" add -A && git -C "$repo2" commit -qm feat
bash "$S" changed "$DRIVER" --feature F2 --repo "$repo2" --base main; rc=$?
eq "$rc" "0" "9a F2 changée -> 0"
bash "$S" changed "$DRIVER" --feature F1 --repo "$repo2" --base main; rc=$?
eq "$rc" "1" "9b F1 non changée -> 1"

# --- 10. filter : sélection par diff + cache PASS ---
sel=$(bash "$S" filter "$DRIVER" --repo "$repo2" --base main --json)
printf '%s' "$sel" | jq -e '.selected | map(.id) | index("F2")' >/dev/null \
  && ok "10a F2 sélectionnée" || ko "10a F2 absente"
printf '%s' "$sel" | jq -e '.selected | map(.id) | index("F1")' >/dev/null \
  && ko "10b F1 sélectionnée à tort" || ok "10b F1 non sélectionnée"
cache="$T/cache"; mkdir -p "$cache"
h=$(bash "$S" hash "$DRIVER" --feature F2 --repo "$repo2")
bash "$V" put --cache-dir "$cache" --isa "$DRIVER" --feature F2 --role verify \
  --files-hash "$h" --verdict PASS --reason test >/dev/null
sel=$(bash "$S" filter "$DRIVER" --repo "$repo2" --base main --json \
  --cache-dir "$cache" --role verify)
printf '%s' "$sel" | jq -e '.cached | index("F2")' >/dev/null \
  && ok "10c F2 PASS mise en cache" || ko "10c F2 absente du cache"
printf '%s' "$sel" | jq -e '.selected | map(.id) | index("F2")' >/dev/null \
  && ko "10d F2 resélectionnée malgré PASS" || ok "10d F2 exclue grâce au cache"
printf 'x\n' >> "$repo2/test/data/controller/firebase_phone_auth_errors_test.dart"
sel=$(bash "$S" filter "$DRIVER" --repo "$repo2" --base main --json \
  --cache-dir "$cache" --role verify)
printf '%s' "$sel" | jq -e '.selected | map(.id) | index("F2")' >/dev/null \
  && ok "10e hash changé -> F2 resélectionnée" || ko "10e cache utilisé à tort"

# --- 10f. chemins .jsonl et délimiteurs <...> ---
cat > "$T/jsonl-isa.md" <<'EOF'
## Features

### F1 · probes

- [ ] ISC-1: sonde `<probes.jsonl>` et `data/events.jsonl`
- [ ] ISC-2: autre
- [ ] ISC-3: autre
EOF
files=$(bash "$S" files "$T/jsonl-isa.md" --feature F1)
printf '%s\n' "$files" | grep -qx 'probes.jsonl' && ok "10f .jsonl entre <> extrait" || ko "10f [$files]"
printf '%s\n' "$files" | grep -qx 'data/events.jsonl' && ok "10g .jsonl avec chemin extrait" || ko "10g [$files]"
printf '%s\n' "$files" | grep -qx 'probes.json' && ko "10h .jsonl tronqué en .json" || ok "10h pas de troncature .json"

# --- 10i. test-cmds : commandes déclarées génériques, injection refusée ---
cat > "$T/cmds-isa.md" <<'EOF'
## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-1 | pytest | check | ok | uv run pytest tests/a.py | literal |

## Features

### F1 · commandes

- [x] **ISC-1** — claim · tool: uv run pytest tests/b.py · anchors_to: literal
- [x] **ISC-2** — claim · tool: pytest tests/c.py; echo pwned · anchors_to: literal
- [x] **ISC-3** — claim · tool: php artisan test --filter ExampleTest
EOF
cmds=$(bash "$S" test-cmds "$T/cmds-isa.md" --feature F1)
printf '%s\n' "$cmds" | grep -qx 'uv run pytest tests/a.py' && ok "10i test-cmds colonne Test Strategy" || ko "10i [$cmds]"
printf '%s\n' "$cmds" | grep -qx 'uv run pytest tests/b.py' && ok "10j test-cmds champ tool:" || ko "10j [$cmds]"
printf '%s\n' "$cmds" | grep -qx 'php artisan test --filter ExampleTest' && ok "10k test-cmds lanceur php artisan" || ko "10k [$cmds]"
printf '%s\n' "$cmds" | grep -q 'pwned\|tests/c.py' && ko "10l injection tool: filtrée" || ok "10l injection tool: filtrée"

# Table Test Strategy à colonnes réordonnées : tool détecté par l'en-tête.
cat > "$T/cmds-reord-isa.md" <<'EOF'
## Test Strategy

| tool | isc | check |
|------|-----|-------|
| pytest tests/z.py | ISC-1 | ok |

## Features

### F1 · commandes réordonnées

- [x] **ISC-1** — claim
EOF
cmds=$(bash "$S" test-cmds "$T/cmds-reord-isa.md" --feature F1)
printf '%s\n' "$cmds" | grep -qx 'pytest tests/z.py' && ok "10m test-cmds colonne tool par en-tête" || ko "10m [$cmds]"

# --- 10n. test-cmds : en erreur / feature absente / commande rejetée par le validateur unifié ---
bash "$S" test-cmds "$T/cmds-isa.md" --feature >/dev/null 2>&1; rc=$?
eq "$rc" "2" "10n test-cmds --feature sans valeur -> code 2"
bash "$S" test-cmds "$T/cmds-isa.md" --feature F9 >/dev/null 2>&1; rc=$?
eq "$rc" "1" "10n2 test-cmds feature absente -> code 1"
bash "$S" test-cmds "$T/absent-isa.md" --feature F1 >/dev/null 2>&1; rc=$?
eq "$rc" "2" "10n3 test-cmds ISA introuvable -> code 2"
cat > "$T/cmds-reject-isa.md" <<'EOF'
## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-1 | phpunit | check | ok | phpunit --bootstrap=evil.php tests | literal |

## Features

### F1 · commandes

- [x] **ISC-1** — claim · tool: pytest -pfoo tests/a.py · anchors_to: literal
EOF
cmds=$(bash "$S" test-cmds "$T/cmds-reject-isa.md" --feature F1)
[ -z "$cmds" ] && ok "10n4 commandes rejetées par le validateur unifié -> liste vide" || ko "10n4 [$cmds] (doivent être filtrées)"

# --- 10o. test-cmds : guillemets, uv --directory et généricité ---
cat > "$T/cmds-hard-isa.md" <<'EOF'
## Features

### F1 · durcissement

- [x] **ISC-1** — claim · tool: pytest "-p" evil · anchors_to: literal
- [x] **ISC-2** — claim · tool: pytest "-pfoo" · anchors_to: literal
- [x] **ISC-3** — claim · tool: pytest "--rootdir=/tmp" · anchors_to: literal
- [x] **ISC-4** — claim · tool: pytest "/etc/passwd" · anchors_to: literal
- [x] **ISC-5** — claim · tool: go test "-toolexec=x" ./pkg · anchors_to: literal
- [x] **ISC-6** — claim · tool: uv run --directory /tmp pytest · anchors_to: literal
- [x] **ISC-7** — claim · tool: uv run --directory=../other pytest · anchors_to: literal
- [x] **ISC-8** — claim · tool: uv run --directory sub pytest · anchors_to: literal
- [x] **ISC-9** — claim · tool: go test ./... · anchors_to: literal
- [x] **ISC-10** — claim · tool: ./vendor/bin/phpunit · anchors_to: literal
- [x] **ISC-11** — claim · tool: php vendor/bin/phpunit · anchors_to: literal
- [x] **ISC-12** — claim · tool: pytest -v · anchors_to: literal
- [x] **ISC-13** — claim · tool: cargo test --all · anchors_to: literal
- [x] **ISC-14** — claim · tool: bun test --coverage · anchors_to: literal
EOF
cmds=$(bash "$S" test-cmds "$T/cmds-hard-isa.md" --feature F1)
for c in 'uv run --directory sub pytest' 'go test ./...' \
         './vendor/bin/phpunit' 'php vendor/bin/phpunit' 'pytest -v' \
         'cargo test --all' 'bun test --coverage'; do
  printf '%s\n' "$cmds" | grep -qxF -- "$c" \
    && ok "10o test-cmds ALLOWED [$c]" || ko "10o test-cmds ALLOWED [$c]"
done
for c in 'pytest "-p" evil' 'pytest "-pfoo"' 'pytest "--rootdir=/tmp"' \
         'pytest "/etc/passwd"' 'go test "-toolexec=x" ./pkg' \
         'uv run --directory /tmp pytest' 'uv run --directory=../other pytest'; do
  if printf '%s\n' "$cmds" | grep -qxF -- "$c"; then
    ko "10p test-cmds BLOCKED [$c]"
  else
    ok "10p test-cmds BLOCKED [$c]"
  fi
done

# --- 11. aucune écriture dans le dépôt cible ---
before=$(git -C "$repo2" status --porcelain)
bash "$S" list "$DRIVER" >/dev/null
bash "$S" files "$DRIVER" --feature F2 >/dev/null
bash "$S" hash "$DRIVER" --feature F2 --repo "$repo2" >/dev/null
bash "$S" changed "$DRIVER" --feature F2 --repo "$repo2" --base main >/dev/null || true
after=$(git -C "$repo2" status --porcelain)
eq "$after" "$before" "11 aucune écriture dans le dépôt cible"

# --- 12. code et manifestes Rust : fichiers de la feature, hash et commandes ---
rs="$T/rs-repo"; mkdir -p "$rs/core/src"; git -C "$rs" init -q
printf 'fn a() {}\n' > "$rs/core/src/lib.rs"; printf '[package]\n' > "$rs/core/Cargo.toml"
cat > "$T/rs-isa.md" <<'RS'
## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-1 | test | a | ok | cargo test --manifest-path core/Cargo.toml -p demo roundtrip | literal |

## Features

### F1 · rust

Fichiers : `core/src/lib.rs`.

- [ ] ISC-1: a
- [ ] ISC-2: b
- [ ] ISC-3: c
RS
files=$(bash "$S" files "$T/rs-isa.md" --feature F1)
printf '%s\n' "$files" | grep -qx 'core/src/lib.rs' && ok "12a .rs extrait" || ko "12a [$files]"
printf '%s\n' "$files" | grep -qx 'core/Cargo.toml' && ok "12b .toml extrait" || ko "12b [$files]"
h1=$(bash "$S" hash "$T/rs-isa.md" --feature F1 --repo "$rs")
printf 'fn b() {}\n' >> "$rs/core/src/lib.rs"
h2=$(bash "$S" hash "$T/rs-isa.md" --feature F1 --repo "$rs")
[ "$h1" != "$h2" ] && ok "12c un .rs modifié change le hash" || ko "12c hash inchangé"
cmds=$(bash "$S" test-cmds "$T/rs-isa.md" --feature F1 --repo "$rs")
eq "$cmds" "cargo test --manifest-path core/Cargo.toml -p demo roundtrip" "12d --manifest-path accepté"
. "$HERE/../test-cmd-validate.sh"
validate_test_cmd 'cargo test --manifest-path=core/Cargo.toml' \
  && ok "12e forme --manifest-path= acceptée" || ko "12e refusée"
for c in 'cargo test --manifest-path /etc/Cargo.toml' 'cargo test --manifest-path ../x/Cargo.toml' \
  'cargo test --manifest-path core/evil.sh' 'cargo test --manifest-path' \
  'cargo test --config core/x.toml'; do
  validate_test_cmd "$c" && ko "12f acceptée à tort [$c]" || ok "12f refusée [$c]"
done

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
