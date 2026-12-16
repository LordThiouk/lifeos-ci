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
printf 'modifié\n' >> "$repo/test/data/controller/firebase_phone_auth_errors_test.dart"
h2=$(bash "$S" hash "$DRIVER" --feature F2 --repo "$repo")
[ "$h1" != "$h2" ] && ok "8b hash change avec le contenu" || ko "8b hash inchangé"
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

# --- 11. aucune écriture dans le dépôt cible ---
before=$(git -C "$repo2" status --porcelain)
bash "$S" list "$DRIVER" >/dev/null
bash "$S" files "$DRIVER" --feature F2 >/dev/null
bash "$S" hash "$DRIVER" --feature F2 --repo "$repo2" >/dev/null
bash "$S" changed "$DRIVER" --feature F2 --repo "$repo2" --base main >/dev/null || true
after=$(git -C "$repo2" status --porcelain)
eq "$after" "$before" "11 aucune écriture dans le dépôt cible"

# --- 12. hash : **ISC** gras + layout workspace `target/` (Actions) ---
cat > "$T/bold-isa.md" <<'EOF'
## Features
### F9 · gras
- [ ] **ISC-91** — claim a · tool: uv run pytest pkg/tests/unit/a.py · anchors_to: literal
- [x] **ISC-92** — claim b · tool: uv run pytest pkg/tests/unit/b.py · anchors_to: literal
- [x] **ISC-93** — claim c · tool: flutter test · anchors_to: literal
EOF
empty_repo="$T/empty-repo"; mkdir -p "$empty_repo"
git -C "$empty_repo" init -q
git -C "$empty_repo" config user.email t@t.t
git -C "$empty_repo" config user.name t
printf 'x\n' > "$empty_repo/README"
git -C "$empty_repo" add -A && git -C "$empty_repo" commit -qm init
h_bold=$(bash "$S" hash "$T/bold-isa.md" --feature F9 --repo "$empty_repo")
empty_sha=$(printf '' | sha256sum | awk '{print $1}')
[ "$h_bold" != "$empty_sha" ] && ok "12a hash non vide avec **ISC** et sans fichier mappé" \
  || ko "12a hash vide malgré **ISC** ($h_bold)"
sed -i 's/- \[x\] \*\*ISC-92\*\*/- [ ] **ISC-92**/' "$T/bold-isa.md"
h_bold2=$(bash "$S" hash "$T/bold-isa.md" --feature F9 --repo "$empty_repo")
[ "$h_bold" != "$h_bold2" ] && ok "12b toggle **ISC-92** change le hash" \
  || ko "12b hash inchangé après toggle gras"

ws="$T/ws"; mkdir -p "$ws/target/pkg/tests/unit"
git -C "$ws/target" init -q
git -C "$ws/target" config user.email t@t.t
git -C "$ws/target" config user.name t
printf 'body\n' > "$ws/target/pkg/tests/unit/a.py"
printf 'body\n' > "$ws/target/pkg/tests/unit/b.py"
git -C "$ws/target" add -A && git -C "$ws/target" commit -qm init
cat > "$T/paths-isa.md" <<'EOF'
## Features
### F8 · paths
- [x] ISC-81: a [preuve: pkg/tests/unit/a.py]
- [x] ISC-82: b [preuve: pkg/tests/unit/b.py]
- [x] ISC-83: c [preuve: pkg/tests/unit/a.py]
EOF
(
  cd "$ws"
  h_ws=$(bash "$S" hash "$T/paths-isa.md" --feature F8 --repo target)
  [ "$h_ws" != "$empty_sha" ] && ok "12c hash-object sous target/ (pas de double préfixe)" \
    || ko "12c hash vide sous layout target/ ($h_ws)"
)

# --- 13. test-cmds : agrège pytest, ignore placeholders ---
cmds=$(bash "$S" test-cmds "$T/bold-isa.md" --feature F9)
printf '%s\n' "$cmds" | grep -q '^uv run --directory pkg pytest tests/unit/a.py tests/unit/b.py$' \
  && ok "13a test-cmds agrège pytest (--directory pkg, sans -q)" || ko "13a test-cmds pytest : [$cmds]"
printf '%s\n' "$cmds" | grep -qx 'flutter test' \
  && ok "13b test-cmds garde flutter test" || ko "13b flutter absent : [$cmds]"
cat > "$T/ph-isa.md" <<'EOF'
## Features
### F7 · ph
- [x] ISC-71: x · tool: scripts/x.py --input <data.jsonl> · anchors_to: literal
- [x] ISC-72: y · tool: uv run pytest pkg/tests/unit/y.py · anchors_to: literal
- [x] ISC-73: z · tool: uv run pytest pkg/tests/unit/z.py · anchors_to: literal
EOF
cmds=$(bash "$S" test-cmds "$T/ph-isa.md" --feature F7)
printf '%s\n' "$cmds" | grep -q 'data\.jsonl\|input' && ko "13c placeholder fuité" || ok "13c placeholder ignoré"
printf '%s\n' "$cmds" | grep -q '^uv run --directory pkg pytest tests/unit/y.py tests/unit/z.py$' \
  && ok "13d pytest restants agrégés (--directory, sans -q)" || ko "13d [$cmds]"
# Chemins hors projet commun : pas de --directory
cat > "$T/mixed-isa.md" <<'EOF'
## Features
### F8 · mix
- [x] ISC-81: a · tool: uv run pytest tests/root.py · anchors_to: literal
- [x] ISC-82: b · tool: uv run pytest other/tests/x.py · anchors_to: literal
- [x] ISC-83: c · tool: uv run pytest tests/root2.py · anchors_to: literal
EOF
cmds=$(bash "$S" test-cmds "$T/mixed-isa.md" --feature F8)
printf '%s\n' "$cmds" | grep -q '^uv run pytest tests/root.py other/tests/x.py tests/root2.py$' \
  && ok "13e sans préfixe commun : pas de --directory" || ko "13e [$cmds]"
printf '%s\n' "$cmds" | grep -q ' -q' && ko "13f -q interdit (porte exige session starts)" \
  || ok "13f agrégat sans -q"

# --- 14. test-cmds : preuves / Verification / --also (pas seulement tool:) ---
cat > "$T/proof-isa.md" <<'EOF'
## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-1 | test | pytest | 0 fail | uv run pytest pkg/tests/unit/a.py | literal |
| ISC-2 | test | pytest | 0 fail | uv run pytest pkg/tests/unit/b.py | literal |

## Features

### F1 · preuve hors tool

- [x] **ISC-1** — claim a · tool: uv run pytest pkg/tests/unit/a.py · anchors_to: literal
- [x] **ISC-2** — claim b · tool: uv run pytest pkg/tests/unit/b.py · anchors_to: literal

## Verification

- ISC-1: PYTHONPATH=pkg/src pytest pkg/tests/unit/a.py -q -> 3 passed ; aussi pkg/tests/unit/extra_from_verif.py
- ISC-2: cas limite — voir pkg/tests/unit/edge_case.py L10
EOF
cat > "$T/proof-prompt.md" <<'EOF'
## Faire
Dans `pkg/tests/unit/prompt_only.py` et/ou `test_bare_sibling.py` :
1. cas limite A
Preuve : sortie brute pytest.
EOF
mkdir -p "$T/proof-repo/pkg/tests/unit"
printf 'x\n' > "$T/proof-repo/pkg/tests/unit/a.py"
printf 'x\n' > "$T/proof-repo/pkg/tests/unit/b.py"
printf 'x\n' > "$T/proof-repo/pkg/tests/unit/extra_from_verif.py"
printf 'x\n' > "$T/proof-repo/pkg/tests/unit/edge_case.py"
printf 'x\n' > "$T/proof-repo/pkg/tests/unit/prompt_only.py"
printf 'x\n' > "$T/proof-repo/pkg/tests/unit/test_bare_sibling.py"
git -C "$T/proof-repo" init -q
git -C "$T/proof-repo" config user.email t@t.t
git -C "$T/proof-repo" config user.name t
git -C "$T/proof-repo" add -A && git -C "$T/proof-repo" commit -qm init

cmds=$(bash "$S" test-cmds "$T/proof-isa.md" --feature F1 \
  --repo "$T/proof-repo" --also "$T/proof-prompt.md")
printf '%s\n' "$cmds" | grep -q 'tests/unit/a.py' && ok "14a tool a.py présent" || ko "14a [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/b.py' && ok "14b tool b.py présent" || ko "14b [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/extra_from_verif.py' \
  && ok "14c Verification → extra_from_verif.py" || ko "14c [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/edge_case.py' \
  && ok "14d Verification → edge_case.py" || ko "14d [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/prompt_only.py' \
  && ok "14e --also prompt → prompt_only.py" || ko "14e [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/test_bare_sibling.py' \
  && ok "14f bare test_*.py résolu sous pkg/tests/unit/" || ko "14f [$cmds]"
printf '%s\n' "$cmds" | grep -q '^uv run --directory pkg pytest' \
  && ok "14g agrégat --directory pkg" || ko "14g [$cmds]"

# --- 15. mélange tests/ + pkg/tests/ + prose pytest (régression spawn) ---
cat > "$T/mix-proof-isa.md" <<'EOF'
## Features

### F1 · mix paths

- [x] **ISC-1** — tool: uv run --directory pkg pytest tests/unit/a.py · anchors_to: literal
- [x] **ISC-2** — tool: uv run --directory pkg pytest tests/unit/b.py · anchors_to: literal

## Verification

- ISC-1: voir pkg/tests/unit/a.py et pkg/tests/unit/extra.py
EOF
cat > "$T/mix-proof-prompt.md" <<'EOF'
Preuves : `pkg/tests/unit/mod_x.py` et `pkg/tests/unit/mod_y.py`.
Lancer pytest dans les logs / preuves du job.
EOF
mkdir -p "$T/mix-repo/pkg/tests/unit"
printf 'x\n' > "$T/mix-repo/pkg/tests/unit/a.py"
printf 'x\n' > "$T/mix-repo/pkg/tests/unit/b.py"
printf 'x\n' > "$T/mix-repo/pkg/tests/unit/extra.py"
printf 'x\n' > "$T/mix-repo/pkg/tests/unit/mod_x.py"
printf 'x\n' > "$T/mix-repo/pkg/tests/unit/mod_y.py"
printf 'x\n' > "$T/mix-repo/pkg/pyproject.toml"
git -C "$T/mix-repo" init -q
git -C "$T/mix-repo" config user.email t@t.t
git -C "$T/mix-repo" config user.name t
git -C "$T/mix-repo" add -A && git -C "$T/mix-repo" commit -qm init

cmds=$(bash "$S" test-cmds "$T/mix-proof-isa.md" --feature F1 \
  --repo "$T/mix-repo" --also "$T/mix-proof-prompt.md")
printf '%s\n' "$cmds" | grep -q '^uv run --directory pkg pytest' \
  && ok "15a mix tests/+pkg/tests/ → --directory pkg" || ko "15a [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/mod_x.py' \
  && ok "15b preuve mod_x dans cmd" || ko "15b [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/mod_y.py' \
  && ok "15c preuve mod_y dans cmd" || ko "15c [$cmds]"
printf '%s\n' "$cmds" | grep -q 'tests/unit/extra.py' \
  && ok "15d Verification extra.py" || ko "15d [$cmds]"
printf '%s\n' "$cmds" | grep -qi 'dans les logs' \
  && ko "15e prose pytest fuitée : [$cmds]" || ok "15e prose pytest rejetée"
n=$(printf '%s\n' "$cmds" | grep -c 'pytest' || true)
[ "$n" -eq 1 ] && ok "15f une seule cmd pytest" || ko "15f $n cmds : [$cmds]"

# --- 16. --directory = projet uv imbriqué (pas le 1er segment) ---
cat > "$T/nested-isa.md" <<'EOF'
## Features

### F1 · nested uv

- [x] **ISC-1** — tool: uv run --directory pkg pytest tests/unit/a.py · anchors_to: literal
- [x] **ISC-2** — preuve `tools/sub/tests/unit/b.py`
EOF
mkdir -p "$T/nested-repo/pkg/tests/unit" "$T/nested-repo/tools/sub/tests/unit"
printf 'x\n' > "$T/nested-repo/pkg/tests/unit/a.py"
printf 'x\n' > "$T/nested-repo/pkg/pyproject.toml"
printf 'x\n' > "$T/nested-repo/tools/sub/tests/unit/b.py"
printf 'x\n' > "$T/nested-repo/tools/sub/pyproject.toml"
git -C "$T/nested-repo" init -q
git -C "$T/nested-repo" config user.email t@t.t
git -C "$T/nested-repo" config user.name t
git -C "$T/nested-repo" add -A && git -C "$T/nested-repo" commit -qm init

cmds=$(bash "$S" test-cmds "$T/nested-isa.md" --feature F1 --repo "$T/nested-repo")
printf '%s\n' "$cmds" | grep -q '^uv run --directory pkg pytest tests/unit/a.py$' \
  && ok "16a pkg reste --directory pkg" || ko "16a [$cmds]"
printf '%s\n' "$cmds" | grep -q '^uv run --directory tools/sub pytest tests/unit/b.py$' \
  && ok "16b tools/sub imbriqué (pas tools/)" || ko "16b [$cmds]"
printf '%s\n' "$cmds" | grep -q '^uv run --directory tools pytest' \
  && ko "16c mauvais --directory tools : [$cmds]" || ok "16c pas de --directory tools seul"

# --- 17. injection tool: refusée (liste blanche) ---
cat > "$T/inj-isa.md" <<'EOF'
## Features

### F1 · inj

- [x] **ISC-1** — tool: pytest tests/unit/a.py; echo pwned · anchors_to: literal
- [x] **ISC-2** — tool: uv run --directory pkg pytest tests/unit/a.py · anchors_to: literal
EOF
mkdir -p "$T/inj-repo/pkg/tests/unit"
printf 'x\n' > "$T/inj-repo/pkg/tests/unit/a.py"
printf 'x\n' > "$T/inj-repo/pkg/pyproject.toml"
git -C "$T/inj-repo" init -q
git -C "$T/inj-repo" config user.email t@t.t
git -C "$T/inj-repo" config user.name t
git -C "$T/inj-repo" add -A && git -C "$T/inj-repo" commit -qm init

cmds=$(bash "$S" test-cmds "$T/inj-isa.md" --feature F1 --repo "$T/inj-repo")
printf '%s\n' "$cmds" | grep -q 'pwned\|;' \
  && ko "17a injection tool: fuitée : [$cmds]" || ok "17a injection tool: filtrée"
printf '%s\n' "$cmds" | grep -q '^uv run --directory pkg pytest tests/unit/a.py$' \
  && ok "17b cmd légitime conservée" || ko "17b [$cmds]"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
