#!/usr/bin/env bash
# Tests de opencode/verify-mech-checks.sh : une preuve (fichier ou SHA) citée
# peut être trouvée sur une autre branche du même dépôt (fetch borné des
# refs refs/heads/*), sous réserve des garde-fous (main/master, verify/*,
# max/*, build/*). Aucun réseau.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
M="$HERE/../verify-mech-checks.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# Fixture : bare origin avec main, bench/measure (merge_v2_batch.py,
# kaggle-isc78/seq/report.json), bench/amb1 (x/util.dart), bench/amb2 (y/util.dart),
# verify/v (evil.dart), max/only (only_max.md), build/only (only_build.md).
# Le dépôt cible est un clone --single-branch : seules les refs de main sont
# en remote-tracking ; le script doit fetch les autres.
mkfixture() {
  local d=$1
  rm -rf "$d"
  mkdir -p "$d"
  git init -q --bare -b main "$d/origin.git"
  git clone -q "$d/origin.git" "$d/seed"
  git -C "$d/seed" config user.email t@t.t
  git -C "$d/seed" config user.name t
  echo base > "$d/seed/base.txt"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm base
  git -C "$d/seed" push -q origin main
  git -C "$d/seed" checkout -q -b bench/measure main
  mkdir -p "$d/seed/kaggle-isc78/seq"
  echo r > "$d/seed/kaggle-isc78/seq/report.json"
  echo m > "$d/seed/merge_v2_batch.py"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm benchfiles
  git -C "$d/seed" push -q origin bench/measure
  git -C "$d/seed" checkout -q -b bench/part main
  mkdir -p "$d/seed/bench-results/pr109/kaggle-isc78/seq" "$d/seed/xunique"
  echo p > "$d/seed/bench-results/pr109/kaggle-isc78/seq/partial-part.json"
  echo n > "$d/seed/xunique/nobound.json"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm partial
  git -C "$d/seed" push -q origin bench/part
  git -C "$d/seed" checkout -q -b bench/amb1 main
  mkdir -p "$d/seed/x" "$d/seed/a/dup"
  echo u1 > "$d/seed/x/util.dart"
  echo p1 > "$d/seed/a/dup/ambpart.json"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm amb1
  git -C "$d/seed" push -q origin bench/amb1
  git -C "$d/seed" checkout -q -b bench/amb2 main
  mkdir -p "$d/seed/y" "$d/seed/b/dup"
  echo u2 > "$d/seed/y/util.dart"
  echo p2 > "$d/seed/b/dup/ambpart.json"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm amb2
  git -C "$d/seed" push -q origin bench/amb2
  git -C "$d/seed" checkout -q -b verify/v main
  echo e > "$d/seed/evil.dart"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm evil
  git -C "$d/seed" push -q origin verify/v
  git -C "$d/seed" checkout -q -b max/only main
  mkdir -p "$d/seed/deep/only"
  echo x > "$d/seed/only_max.md"
  echo m > "$d/seed/deep/only/maxpart.json"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm maxonly
  git -C "$d/seed" push -q origin max/only
  git -C "$d/seed" checkout -q -b build/only main
  echo x > "$d/seed/only_build.md"
  git -C "$d/seed" add -A
  git -C "$d/seed" commit -qm buildonly
  git -C "$d/seed" push -q origin build/only
  git clone -q --single-branch --branch main "$d/origin.git" "$d/tgt"
}

cat > "$T/isa_ok.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: merge_v2_batch.py]
- [ ] ISC-2: deux. [preuve: kaggle-isc78/seq/report.json]

## Anti-claims

- Anti: test.
EOF

cat > "$T/isa_amb.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: util.dart]

## Anti-claims

- Anti: test.
EOF

cat > "$T/isa_guards.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: only_max.md]
- [ ] ISC-2: deux. [preuve: evil.dart]
- [ ] ISC-3: trois. [preuve: only_build.md]

## Anti-claims

- Anti: test.
EOF

d="$T/fixture"; mkfixture "$d"
sha=$(git -C "$d/seed" rev-parse bench/measure)
cat > "$T/isa_sha.md" <<EOF
---
task: test
---
## Features

SHA $sha

## Anti-claims

- Anti: test.
EOF

# 1. preuves sur une autre branche (nom seul et chemin complet) -> OK
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_ok.md" --feature F0 --base main \
  --out "$T/ok.md" --json "$T/ok.json" >/dev/null; rc=$?
eq "$rc" "0" "1a preuves sur autre branche -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0 and .evidence.unanchored==0' "$T/ok.json" >/dev/null \
  && ok "1b evidence PASS" || ko "1b evidence"
grep -q 'résolu sur la branche bench/measure : merge_v2_batch.py' "$T/ok.md" \
  && ok "1c note nom seul" || ko "1c note nom seul"
grep -q 'résolu sur la branche bench/measure : kaggle-isc78/seq/report.json' "$T/ok.md" \
  && ok "1d note chemin complet" || ko "1d note chemin complet"
if grep -q 'absent :' "$T/ok.md"; then ko "1e aucune absence attendue"; else ok "1e aucune absence attendue"; fi

# 2. SHA sur une autre branche -> OK
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_sha.md" --base main \
  --out "$T/sha.md" --json "$T/sha.json" >/dev/null; rc=$?
eq "$rc" "0" "2a SHA sur autre branche -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.unanchored==0' "$T/sha.json" >/dev/null \
  && ok "2b evidence PASS" || ko "2b evidence"
grep -q "SHA $sha ancré sur la branche bench/measure" "$T/sha.md" \
  && ok "2c note SHA" || ko "2c note SHA"

# 3. fichier ambigu entre deux branches -> FAIL
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_amb.md" --feature F0 --base main \
  --out "$T/amb.md" --json "$T/amb.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "3a ambigu -> code 0 (--allow-fail)"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/amb.json" >/dev/null \
  && ok "3b ambigu -> FAIL" || ko "3b ambigu"
grep -q 'ambigu : util.dart -> x/util.dart, y/util.dart' "$T/amb.md" \
  && ok "3c note ambigu" || ko "3c note ambigu"

# 4. preuve seulement sur verify/*, max/*, build/* -> FAIL (gardes)
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_guards.md" --feature F0 --base main \
  --out "$T/guards.md" --json "$T/guards.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "4a preuves sur branches de verdict -> code 0 (--allow-fail)"
jq -e '.evidence.status=="FAIL" and .evidence.missing==3' "$T/guards.json" >/dev/null \
  && ok "4b evidence FAIL, 3 absentes" || ko "4b evidence"
grep -q 'absent : only_max.md' "$T/guards.md" \
  && ok "4c only_max.md absente" || ko "4c only_max.md"

# 5. fetch impossible -> FAIL comme avant
d2="$T/nofetch"; mkdir -p "$d2/repo"
git init -q -b main "$d2/repo"
echo base > "$d2/repo/base.txt"
git -C "$d2/repo" add -A
git -C "$d2/repo" -c user.email=t@t.t -c user.name=t commit -qm base
git -C "$d2/repo" remote add origin "$d2/inexistant.git"
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d2/repo" --isa "$T/isa_ok.md" --feature F0 --base main \
  --out "$T/nofetch.md" --json "$T/nofetch.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "5a fetch impossible -> code 0 (--allow-fail)"
jq -e '.evidence.status=="FAIL" and .evidence.missing==2' "$T/nofetch.json" >/dev/null \
  && ok "5b fetch impossible : 2 absentes" || ko "5b fetch impossible"
grep -q 'absent : merge_v2_batch.py' "$T/nofetch.md" \
  && ok "5c absence notée" || ko "5c absence notée"

# 6. chemin partiel unique sur une autre branche -> OK
cat > "$T/isa_partial_ok.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: kaggle-isc78/seq/partial-part.json]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_partial_ok.md" --feature F0 --base main \
  --out "$T/partial_ok.md" --json "$T/partial_ok.json" >/dev/null; rc=$?
eq "$rc" "0" "6a chemin partiel unique -> code 0"
jq -e '.evidence.status=="PASS" and .evidence.missing==0' "$T/partial_ok.json" >/dev/null \
  && ok "6b chemin partiel unique -> PASS" || ko "6b chemin partiel unique"
grep -q 'résolu sur la branche bench/part : kaggle-isc78/seq/partial-part.json -> bench-results/pr109/kaggle-isc78/seq/partial-part.json' "$T/partial_ok.md" \
  && ok "6c note chemin partiel" || ko "6c note chemin partiel"

# 7. chemin partiel ambigu entre deux branches -> FAIL
cat > "$T/isa_partial_amb.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: dup/ambpart.json]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_partial_amb.md" --feature F0 --base main \
  --out "$T/partial_amb.md" --json "$T/partial_amb.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "7a chemin partiel ambigu -> code 0 (--allow-fail)"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/partial_amb.json" >/dev/null \
  && ok "7b chemin partiel ambigu -> FAIL" || ko "7b chemin partiel ambigu"
grep -q 'ambigu : dup/ambpart.json -> a/dup/ambpart.json, b/dup/ambpart.json' "$T/partial_amb.md" \
  && ok "7c note ambiguïté chemin partiel" || ko "7c note ambiguïté chemin partiel"

# 8. faux suffixe sans frontière de dossier -> FAIL
cat > "$T/isa_partial_boundary.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: unique/nobound.json]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_partial_boundary.md" --feature F0 --base main \
  --out "$T/partial_boundary.md" --json "$T/partial_boundary.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "8a faux suffixe sans frontière -> code 0 (--allow-fail)"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/partial_boundary.json" >/dev/null \
  && ok "8b faux suffixe sans frontière -> FAIL" || ko "8b faux suffixe sans frontière"
grep -q 'absent : unique/nobound.json' "$T/partial_boundary.md" \
  && ok "8c faux suffixe absent" || ko "8c faux suffixe absent"

# 9. chemin partiel seulement sur max/* -> FAIL
cat > "$T/isa_partial_max.md" <<'EOF'
---
task: test
---
## Features

### F0 · feature test

Why: test.

- [ ] ISC-1: un. [preuve: only/maxpart.json]

## Anti-claims

- Anti: test.
EOF
GITLEAKS_BIN=/bin/true bash "$M" --repo "$d/tgt" --isa "$T/isa_partial_max.md" --feature F0 --base main \
  --out "$T/partial_max.md" --json "$T/partial_max.json" --allow-fail >/dev/null; rc=$?
eq "$rc" "0" "9a chemin partiel sur max -> code 0 (--allow-fail)"
jq -e '.evidence.status=="FAIL" and .evidence.missing>=1' "$T/partial_max.json" >/dev/null \
  && ok "9b chemin partiel sur max -> FAIL" || ko "9b chemin partiel sur max"
grep -q 'absent : only/maxpart.json' "$T/partial_max.md" \
  && ok "9c chemin partiel sur max absent" || ko "9c chemin partiel sur max absent"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
