#!/usr/bin/env bash
# Tests de opencode/verify-verdict.sh : clé de cache, lecture/écriture,
# réutilisation PASS uniquement au même hash, lecture de task_done.md et
# assemblage par ISA.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
V="$HERE/../verify-verdict.sh"
S="$HERE/../isa-features.sh"
BACKEND="$HERE/fixtures/isa-backend-lot.md"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# --- 1. clé déterministe et sensible à chaque composant ---
k=$(bash "$V" key isa F0 verify abc)
k2=$(bash "$V" key isa F0 verify abc)
eq "$k" "$k2" "1a clé stable"
for args in "isa2 F0 verify abc" "isa F1 verify abc" "isa F0 autre abc" "isa F0 verify def"; do
  k3=$(bash "$V" key $args)
  [ "$k" != "$k3" ] && ok "1b clé différente pour [$args]" || ko "1b clé identique pour [$args]"
done

# --- 2. put/get PASS au même hash, refus sinon ---
cache="$T/cache"
bash "$V" put --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify \
  --files-hash h1 --verdict PASS --reason "ok" --sha deadbeef >/dev/null
f="$cache/verdicts/isa-backend-lot/F2/verify.json"
[ -f "$f" ] && ok "2a fichier de cache créé" || ko "2a fichier de cache absent"
out=$(bash "$V" get --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify --files-hash h1)
eq "$out" "PASS" "2b get PASS au même hash"
bash "$V" get --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify --files-hash h2 >/dev/null 2>&1; rc=$?
eq "$rc" "1" "2c get refusé si hash différent"
bash "$V" get --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role autre --files-hash h1 >/dev/null 2>&1; rc=$?
eq "$rc" "1" "2d get refusé si rôle différent"
jq -e '.verdict=="PASS" and .files_hash=="h1" and .sha=="deadbeef"' "$f" >/dev/null \
  && ok "2e JSON de cache correct" || ko "2e JSON de cache"

# --- 3. un BLOCK n'est jamais relu comme PASS ---
bash "$V" put --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify \
  --files-hash h1 --verdict BLOCK --reason "échec" >/dev/null
bash "$V" get --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify --files-hash h1 >/dev/null 2>&1; rc=$?
eq "$rc" "1" "3a BLOCK non relu comme PASS"
bash "$V" put --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify \
  --files-hash h1 --verdict FAIL >/dev/null
jq -e '.verdict=="BLOCK"' "$f" >/dev/null && ok "3b FAIL normalisé en BLOCK" || ko "3b FAIL non normalisé"
bash "$V" put --cache-dir "$cache" --isa "$BACKEND" --feature F2 --role verify \
  --files-hash h1 --verdict OUI >/dev/null 2>&1; rc=$?
eq "$rc" "2" "3c verdict inconnu refusé"

# --- 4. from-task-done : seule la première ligne compte ---
printf '{"status":"pass"}\nblah\n' > "$T/pass.md"
eq "$(bash "$V" from-task-done "$T/pass.md")" "PASS" "4a pass"
printf '{"status":"block"}\n' > "$T/block.md"
eq "$(bash "$V" from-task-done "$T/block.md")" "BLOCK" "4b block"
printf '{"status":"fail"}\n' > "$T/fail.md"
eq "$(bash "$V" from-task-done "$T/fail.md")" "BLOCK" "4c fail -> BLOCK"
printf '{"status":"pass"}\n{"status":"block"}\n' > "$T/multi.md"
eq "$(bash "$V" from-task-done "$T/multi.md")" "PASS" "4d première ligne seulement"
printf 'PASS\n{"status":"pass"}\n' > "$T/badfirst.md"
eq "$(bash "$V" from-task-done "$T/badfirst.md")" "BLOCK" "4e première ligne non conforme -> BLOCK"
bash "$V" from-task-done "$T/absent.md" >/dev/null 2>&1; rc=$?
eq "$rc" "2" "4f fichier absent -> code 2"

# --- 5. assemblage : PASS seulement si toutes les features ont un PASS au bon hash ---
repo="$T/repo"; mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.email t@t.t
git -C "$repo" config user.name t
mkdir -p "$repo/app/Services"
printf '<?php\n' > "$repo/app/Services/OfferService.php"
git -C "$repo" add -A && git -C "$repo" commit -qm init
cache2="$T/cache2"
ids=$(bash "$S" list "$BACKEND" --json | jq -r '.features[].id')
while IFS= read -r id; do
  [ -n "$id" ] || continue
  h=$(bash "$S" hash "$BACKEND" --feature "$id" --repo "$repo")
  bash "$V" put --cache-dir "$cache2" --isa "$BACKEND" --feature "$id" --role verify \
    --files-hash "$h" --verdict PASS >/dev/null
done <<< "$ids"
out=$(bash "$V" assemble --cache-dir "$cache2" --isa "$BACKEND" --role verify --repo "$repo" --json)
printf '%s' "$out" | jq -e '.verdict=="PASS" and (.features|length)==8' >/dev/null \
  && ok "5a assemble PASS (8 features)" || ko "5a assemble PASS [$out]"
bash "$V" assemble --cache-dir "$cache2" --isa "$BACKEND" --role verify --repo "$repo" >/dev/null; rc=$?
eq "$rc" "0" "5b assemble PASS -> code 0"

# --- 6. un BLOCK, un hash faux ou un rôle absent bloque l'assemblage ---
h=$(bash "$S" hash "$BACKEND" --feature F3 --repo "$repo")
bash "$V" put --cache-dir "$cache2" --isa "$BACKEND" --feature F3 --role verify \
  --files-hash "$h" --verdict BLOCK --reason "test" >/dev/null
out=$(bash "$V" assemble --cache-dir "$cache2" --isa "$BACKEND" --role verify --repo "$repo" --json); rc=$?
eq "$rc" "1" "6a BLOCK -> code 1"
printf '%s' "$out" | jq -e '.verdict=="BLOCK" and (.blocked|contains("F3"))' >/dev/null \
  && ok "6b BLOCK nomme F3" || ko "6b BLOCK ne nomme pas F3 [$out]"
bash "$V" put --cache-dir "$cache2" --isa "$BACKEND" --feature F3 --role verify \
  --files-hash "$h" --verdict PASS >/dev/null
bash "$V" put --cache-dir "$cache2" --isa "$BACKEND" --feature F0 --role verify \
  --files-hash faux --verdict PASS >/dev/null
out=$(bash "$V" assemble --cache-dir "$cache2" --isa "$BACKEND" --role verify --repo "$repo" --json); rc=$?
eq "$rc" "1" "6c hash faux -> code 1"
printf '%s' "$out" | jq -e '.blocked|contains("F0")' >/dev/null \
  && ok "6d hash faux nomme F0" || ko "6d hash faux [$out]"
bash "$V" assemble --cache-dir "$cache2" --isa "$BACKEND" --role autre --repo "$repo" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "6e rôle sans verdict -> code 1"

# --- 7. cache vide -> BLOCK, pas de PASS implicite ---
bash "$V" assemble --cache-dir "$T/vide" --isa "$BACKEND" --role verify --repo "$repo" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "7 cache vide -> code 1"
bash "$V" assemble --cache-dir "$T/vide" --isa "$T/absent.md" --role verify >/dev/null 2>&1; rc=$?
eq "$rc" "2" "7b ISA absente -> code 2"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
