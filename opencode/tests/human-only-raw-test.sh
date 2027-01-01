#!/usr/bin/env bash
# Correctif 1 : feature à preuves humaines seulement.
# - isa-features.sh human-only : PASS ssi tous les ISC sont humains (scope:human
#   ligne/titre, ou preuve HUMAIN signée), sans jamais modifier l'ISA.
# - verify-raw-tests.sh run/gate : 0 commande accepté uniquement avec le fichier
#   scellé PASS et le marqueur « 0 commande — feature à preuves humaines seulement ».
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../isa-features.sh"
R="$HERE/../verify-raw-tests.sh"
WF="$HERE/../../.github/workflows/_agent-run.yml"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

cat > "$T/human-isa.md" <<'ISA'
## Features

### F1 · humain en ligne

- [x] **ISC-1** — direct réel [scope:human — direct réel fr-01]
- [x] **ISC-2** — direct réel [scope:human — direct réel fr-02]

### F2 · mixte

- [x] **ISC-3** — direct [scope:human — direct réel]
- [ ] **ISC-4** — automatique

### F3 · humain par titre [scope:human — preuves manuelles]

- [x] **ISC-5** — direct réel
- [x] **ISC-6** — direct réel

### F4 · preuve signée

- [x] **ISC-7** — direct réel

### F5 · vide
- [ ] **ISC-8** — autre

## Verification

- ISC-7: HUMAIN — direct réel [human-sig:hmac-sha256:abcdef12]
ISA

before=$(sha256sum "$T/human-isa.md" | awk '{print $1}')
out=$(bash "$S" human-only "$T/human-isa.md" --feature F1); rc=$?
eq "$rc" "0" "1a human-only F1 (ligne) -> code 0"
eq "$out" "PASS" "1b human-only F1 -> PASS"
out=$(bash "$S" human-only "$T/human-isa.md" --feature F2 2>&1); rc=$?
eq "$rc" "1" "1c human-only F2 mixte -> code 1"
printf '%s' "$out" | grep -q '^BLOCK .*ISC-4' && ok "1d F2 nomme ISC-4" || ko "1d [$out]"
out=$(bash "$S" human-only "$T/human-isa.md" --feature F3); rc=$?
eq "$rc" "0" "1e human-only F3 (titre ###) -> code 0"
out=$(bash "$S" human-only "$T/human-isa.md" --feature F4); rc=$?
eq "$rc" "0" "1f human-only F4 (preuve signée) -> code 0"
out=$(bash "$S" human-only "$T/human-isa.md" --feature F5 2>&1); rc=$?
eq "$rc" "1" "1g human-only F5 non humain -> code 1"
out=$(bash "$S" human-only "$T/human-isa.md" --feature F9 2>&1); rc=$?
eq "$rc" "1" "1h human-only feature absente -> code 1"
bash "$S" human-only "$T/human-isa.md" --feature >/dev/null 2>&1; rc=$?
eq "$rc" "2" "1i human-only --feature sans valeur -> code 2"
after=$(sha256sum "$T/human-isa.md" | awk '{print $1}')
eq "$after" "$before" "1j human-only ne modifie jamais l'ISA (aucune coche)"

# --- 2. run/gate : 0 commande humain seulement ---
: > "$T/cmds-vide.txt"
printf 'PASS\n' > "$T/human-pass.txt"
printf 'BLOCK ISC hors humain\n' > "$T/human-block.txt"
mkdir -p "$T/repo"
out=$(bash "$R" run --cmds-file "$T/cmds-vide.txt" --dir "$T/repo" --out "$T/human.log" \
  --human-only-file "$T/human-pass.txt"); rc=$?
eq "$rc" "0" "2a run sans commande + humain PASS -> code 0"
grep -Fxq '### 0 commande — feature à preuves humaines seulement' "$T/human.log" \
  && ok "2b marqueur 0 commande humain" || ko "2b marqueur absent"
out=$(bash "$R" gate --log "$T/human.log" --human-only-file "$T/human-pass.txt"); rc=$?
eq "$rc" "0" "2c gate humain -> code 0"
eq "$out" "PASS 0 commande — feature à preuves humaines seulement" "2d gate humain -> PASS explicite"
out=$(bash "$R" gate --log "$T/human.log" 2>&1); rc=$?
eq "$rc" "1" "2e gate sans fichier scellé -> code 1 (fail-closed)"
out=$(bash "$R" gate --log "$T/human.log" --human-only-file "$T/human-block.txt" 2>&1); rc=$?
eq "$rc" "1" "2f gate fichier BLOCK -> code 1"
out=$(bash "$R" run --cmds-file "$T/cmds-vide.txt" --dir "$T/repo" --out "$T/noflag.log"); rc=$?
eq "$rc" "0" "2g run sans flag -> code 0"
grep -Fxq '### aucune commande déclarée' "$T/noflag.log" \
  && ok "2h sans flag marqueur aucune commande conservé" || ko "2h marqueur modifié"
out=$(bash "$R" gate --log "$T/noflag.log" --human-only-file "$T/human-pass.txt" 2>&1); rc=$?
eq "$rc" "1" "2i marqueur aucune commande reste BLOCK même avec flag PASS"

# --- 3. workflow : scellement human-only et passage aux portes ---
grep -q 'isa-features.sh" human-only' "$WF" || ko "3a workflow ne calcule pas human-only"
grep -q 'verify-human-only.txt' "$WF" || ko "3b workflow sans fichier scellé human-only"
[ "$(grep -c -- '--human-only-file "\$STATE_DIR/verify-human-only.txt"' "$WF" || true)" -ge 2 ] \
  && ok "3c run et gate reçoivent le fichier scellé" || ko "3c flag --human-only-file manquant"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
