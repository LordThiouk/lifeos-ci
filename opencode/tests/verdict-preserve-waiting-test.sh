#!/usr/bin/env bash
# Correctifs 2 & 3 :
# - un échec sans verdict (put-failure) ne supprime/alterne jamais un verdict PASS
#   existant : il note l'échec à côté (.failure.json) ;
# - la note au hash courant classe la feature WAITING (jamais retryable/build),
#   l'ancien verdict PASS reste lisible via get ;
# - seul un BLOCK explicite est retryable (relance build autorisée).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
V="$HERE/../verify-verdict.sh"
S="$HERE/../isa-features.sh"
VP="$HERE/../verify-parallel-plan.sh"
MP="$HERE/../max-parallel-plan.sh"
WF="$HERE/../../.github/workflows"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

cat > "$T/isa.md" <<'ISA'
## Features

### F1 · première

- [x] **ISC-1** — un
- [x] **ISC-2** — deux
- [x] **ISC-3** — trois

### F2 · seconde

- [x] **ISC-4** — un
- [x] **ISC-5** — deux
- [x] **ISC-6** — trois
ISA
repo="$T/repo"; mkdir -p "$repo/app"; printf '<?php\n' > "$repo/app/A.php"
git -C "$repo" init -q
git -C "$repo" config user.email t@t.t
git -C "$repo" config user.name t
git -C "$repo" add -A && git -C "$repo" commit -qm init

h1=$(bash "$S" hash "$T/isa.md" --feature F1 --repo "$repo")
h2=$(bash "$S" hash "$T/isa.md" --feature F2 --repo "$repo")
cache="$T/cache"

# --- 1. put-failure : ancien PASS intact, note à côté ---
bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --role code-review \
  --files-hash "$h1" --verdict PASS --sha deadbeef --model m >/dev/null
fpass="$cache/verdicts/isa/F1/code-review.json"
ffail="$cache/verdicts/isa/F1/code-review.failure.json"
before=$(sha256sum "$fpass" | awk '{print $1}')
out=$(bash "$V" put-failure --cache-dir "$cache" --isa "$T/isa.md" --feature F1 \
  --role code-review --files-hash "$h1" --status quota --reason "quota épuisé" \
  --sha deadbeef --model m); rc=$?
eq "$rc" "0" "1a put-failure -> code 0"
eq "$out" "$ffail" "1b note écrite dans <role>.failure.json"
after=$(sha256sum "$fpass" | awk '{print $1}')
eq "$after" "$before" "1c verdict PASS existant non modifié (octets identiques)"
out=$(bash "$V" get --cache-dir "$cache" --isa "$T/isa.md" --feature F1 \
  --role code-review --files-hash "$h1")
eq "$out" "PASS" "1d get relit l'ancien PASS intact"
out=$(bash "$V" get-failure --cache-dir "$cache" --isa "$T/isa.md" --feature F1 \
  --role code-review --files-hash "$h1" --field status)
eq "$out" "quota" "1e get-failure status"
out=$(bash "$V" get-failure --cache-dir "$cache" --isa "$T/isa.md" --feature F1 \
  --role code-review --files-hash "$h1")
eq "$out" "quota épuisé" "1f get-failure raison"
bash "$V" get-failure --cache-dir "$cache" --isa "$T/isa.md" --feature F1 \
  --role code-review --files-hash autre >/dev/null 2>&1; rc=$?
eq "$rc" "1" "1g get-failure ignore un autre hash"

# --- 2. plan verify : WAITING, jamais retryable ; BLOCK explicite retryable ---
for role in silas forge-audit; do
  bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --role "$role" \
    --files-hash "$h1" --verdict PASS --sha deadbeef --model m >/dev/null
done
# F2 : BLOCK explicite d'un rôle, les autres PASS
bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F2 --role code-review \
  --files-hash "$h2" --verdict BLOCK --reason "test rouge" --sha deadbeef --model m >/dev/null
for role in silas forge-audit; do
  bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F2 --role "$role" \
    --files-hash "$h2" --verdict PASS --sha deadbeef --model m >/dev/null
done
fv=$(bash "$VP" feature-verdict --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --repo "$repo")
eq "$fv" "WAITING" "2a verify F1 (note) -> WAITING"
fv=$(bash "$VP" feature-verdict --cache-dir "$cache" --isa "$T/isa.md" --feature F2 --repo "$repo")
eq "$fv" "BLOCK" "2b verify F2 (BLOCK explicite) -> BLOCK"
waiting=$(bash "$VP" waiting-features --cache-dir "$cache" --isa "$T/isa.md" --repo "$repo" --features "F1,F2")
eq "$waiting" "F1" "2c waiting-features liste F1 seul"
retry=$(bash "$VP" retryable-features --cache-dir "$cache" --isa "$T/isa.md" --repo "$repo" --features "F1,F2")
eq "$retry" "F2" "2d retryable-features liste F2 seul (jamais F1)"
blocked=$(bash "$VP" blocked-features --cache-dir "$cache" --isa "$T/isa.md" --repo "$repo" --features "F1,F2")
eq "$blocked" "$(printf 'F1\nF2')" "2e blocked-features garde F1 et F2 (non PASS)"

# --- 3. plan max : WAITING, all-pass=no ; BLOCK explicite retryable ---
bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --role max \
  --files-hash "$h1" --verdict PASS --sha deadbeef --model m >/dev/null
bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F2 --role max \
  --files-hash "$h2" --verdict BLOCK --reason "max fail" --sha deadbeef --model m >/dev/null
bash "$V" put-failure --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --role max \
  --files-hash "$h1" --status silence --reason "modèle muet" --sha deadbeef --model m >/dev/null
fv=$(bash "$MP" feature-verdict --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --repo "$repo")
eq "$fv" "WAITING" "3a max F1 (note) -> WAITING"
all=$(bash "$MP" all-pass --cache-dir "$cache" --isa "$T/isa.md" --repo "$repo" --features "F1,F2")
eq "$all" "no" "3b all-pass=no avec F1 WAITING"
waiting=$(bash "$MP" waiting-features --cache-dir "$cache" --isa "$T/isa.md" --repo "$repo" --features "F1,F2")
eq "$waiting" "F1" "3c max waiting-features F1 seul"
retry=$(bash "$MP" retryable-features --cache-dir "$cache" --isa "$T/isa.md" --repo "$repo" --features "F1,F2")
eq "$retry" "F2" "3d max retryable-features F2 seul"

# --- 4. un vrai verdict remplace la note (sans toucher l'ancien avant) ---
bash "$V" put --cache-dir "$cache" --isa "$T/isa.md" --feature F1 --role code-review \
  --files-hash "$h1" --verdict PASS --sha newsha --model m2 >/dev/null
[ ! -f "$ffail" ] && ok "4a put réel retire la note d'échec" || ko "4a note encore présente"
out=$(bash "$V" get-failure --cache-dir "$cache" --isa "$T/isa.md" --feature F1 \
  --role code-review --files-hash "$h1" 2>/dev/null || true)
eq "$out" "" "4b get-failure vide après verdict réel"

# --- 5. workflow : préservation du PASS et retry filtré ---
grep -q 'put-failure' "$WF/_agent-run.yml" && ok "5a workflow note l'échec à côté" \
  || ko "5a put-failure absent"
grep -q 'rm -f "$vf"' "$WF/_agent-run.yml" && ko "5b suppression ancien verdict encore présente" \
  || ok "5b aucune suppression de verdict dans reject_cache_hit"
grep -q 'verdict existant conservé' "$WF/_agent-run.yml" && ok "5c log conservation" \
  || ko "5c log conservation absent"
grep -q 'needs.collect.outputs.retryable_features' "$WF/fr-verify-parallel.yml" \
  && ok "5d verify retry sur retryable_features" || ko "5d verify retry non filtré"
grep -q 'needs.collect.outputs.retryable_features' "$WF/fr-max-parallel.yml" \
  && ok "5e max retry sur retryable_features" || ko "5e max retry non filtré"
grep -q 'waiting_features' "$WF/fr-verify-parallel.yml" \
  && grep -q 'waiting_features' "$WF/fr-max-parallel.yml" \
  && ok "5f sorties waiting_features exposées" || ko "5f waiting_features absent"
grep -q 'WAITING_VERIFY' "$WF/fr-fullrun.yml" \
  && grep -q 'attente de décision, pas de relance build' "$WF/fr-fullrun.yml" \
  && ok "5g fullrun n'relance pas build sur échec sans verdict" || ko "5g garde fullrun absente"
grep -q 'all-pass' "$WF/fr-max-parallel.yml" && grep -q 'all_pass' "$WF/fr-max-parallel.yml" \
  && ok "5h all_pass conservé" || ko "5h all_pass absent"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
