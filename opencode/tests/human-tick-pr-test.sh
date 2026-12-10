#!/usr/bin/env bash
# Tests lot A /human-tick — ISA de démonstration (copie locale).
#   1 accepté + refus (mauvais auteur, case non marquée, clé absente, signature invalide)
#   bash opencode/tests/human-tick-pr-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

HT="$root/opencode/human-tick-pr.sh"
[ -x "$HT" ] || chmod +x "$HT"
[ -f "$HT" ] || ko "human-tick-pr.sh introuvable"

WF="$root/.github/workflows/isa-human-tick.yml"
[ -f "$WF" ] || ko "isa-human-tick.yml introuvable"
TPL="$root/docs/templates/product-isa-human-tick-caller.yml"
[ -f "$TPL" ] || ko "modèle caller produit introuvable"

# --- Fixture ISA démo (3 features, human + non-human) -----------------------
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ISA="$tmp/ISA.md"
cat > "$ISA" <<'EOF'
---
task: Démo human-tick (lot A lifeos-ci)
slug: 2026-12-10-human-tick-demo
phase: observe
progress: 0/4
---

## Features

### F1 · Ratification humaine démo

- [ ] ISC-HT-1: Papa ratifie la démo human-tick. [scope:human — ratification Papa pour démo /human-tick lot A]

### F2 · Claim build (non human)

- [ ] ISC-HT-2: Smoke bash OK (preuve outil, jamais human-tick).

### F3 · Seconde ratification + claim outil

- [ ] ISC-HT-3: Papa confirme non-merge. [scope:human — confirmation non-merge branche démo]
- [ ] ISC-HT-4: README démo présent.

## Verification

EOF

# --- 0. Structure workflow / template ---------------------------------------
grep -q 'workflow_call:' "$WF" || ko "workflow sans workflow_call"
grep -q 'workflow_dispatch:' "$WF" || ko "workflow sans workflow_dispatch"
grep -q 'LordThiouk' "$WF" || ko "garde LordThiouk absente"
grep -q 'human-tick-pr.sh' "$WF" || ko "workflow n'appelle pas human-tick-pr.sh"
grep -q 'pull-requests: write' "$WF" || ko "permissions PR write absentes"
grep -q 'workflow_call' "$TPL" || ko "template caller sans workflow_call"
grep -q 'issue_comment' "$TPL" || ko "template caller sans issue_comment"
grep -q 'extra_repos' "$WF" && ko "workflow ne doit pas toucher extra_repos"
ok "workflow + template : call/dispatch, garde acteur, pas extra_repos"

# --- 1. authorize ------------------------------------------------------------
out=$(bash "$HT" authorize LordThiouk) || ko "LordThiouk refusé"
echo "$out" | grep -q ok || ko "authorize LordThiouk sans ok"
set +e
bash "$HT" authorize evil-bot >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -eq 10 ] || ko "mauvais auteur : exit=$rc attendu 10"
set +e
bash "$HT" authorize LordThiouk other >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -eq 10 ] || ko "triggering_actor mauvais : exit=$rc attendu 10"
ok "authorize : LordThiouk ok, mauvais auteur refuse (exit 10)"

# --- 2. parse-comment --------------------------------------------------------
parsed=$(printf '/human-tick ISC-HT-1\n' | bash "$HT" parse-comment)
echo "$parsed" | grep -qx 'isa_path=' || ko "isa_path devrait être vide"
echo "$parsed" | grep -qx 'iscs=ISC-HT-1' || ko "iscs ISC-HT-1 attendu : $parsed"

parsed=$(printf '/human-tick MEMORY/WORK/x/ISA.md ISC-HT-1 ISC-HT-3\n' | bash "$HT" parse-comment)
echo "$parsed" | grep -qx 'isa_path=MEMORY/WORK/x/ISA.md' || ko "isa_path parse : $parsed"
echo "$parsed" | grep -qx 'iscs=ISC-HT-1 ISC-HT-3' || ko "iscs multi : $parsed"

set +e
printf 'hello ISC-HT-1\n' | bash "$HT" parse-comment >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -ne 0 ] || ko "commentaire sans /human-tick accepté"
set +e
printf '/human-tick ISC-BAD!\n' | bash "$HT" parse-comment >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -ne 0 ] || ko "ISC invalide acceptée"
ok "parse-comment : ancré /human-tick, ISC regex, chemin optionnel"

# --- 3. candidates (jamais d'écriture) --------------------------------------
before=$(sha256sum "$ISA" | awk '{print $1}')
cands=$(bash "$HT" candidates "$ISA" | tr '\n' ' ')
echo "$cands" | grep -q 'ISC-HT-1' || ko "ISC-HT-1 candidate absente : $cands"
echo "$cands" | grep -q 'ISC-HT-3' || ko "ISC-HT-3 candidate absente : $cands"
echo "$cands" | grep -q 'ISC-HT-2' && ko "ISC-HT-2 non-human listée : $cands"
echo "$cands" | grep -q 'ISC-HT-4' && ko "ISC-HT-4 non-human listée : $cands"
after=$(sha256sum "$ISA" | awk '{print $1}')
[ "$before" = "$after" ] || ko "candidates a modifié l'ISA"
grep -q '\[scope:human' "$ISA" || ko "fixture sans scope:human"
# Compter les marqueurs : candidates ne doit pas en ajouter
n_scope=$(grep -c '\[scope:human' "$ISA" || true)
[ "$n_scope" -eq 2 ] || ko "nombre de scope:human inattendu : $n_scope"
ok "candidates : HT-1/HT-3 seulement, ISA inchangée, pas d'auto-marquage"

# --- 4. evidence + comment-body ---------------------------------------------
ev=$(bash "$HT" evidence --pr 42 --sha abcdef1 --run-url "https://example.test/run/1")
[ "${#ev}" -ge 20 ] || ko "evidence trop courte"
[[ "$ev" != *'"'* ]] || ko "evidence contient guillemet"
body=$(bash "$HT" comment-body --status ok --isc ISC-HT-1 --sha abcdef1 \
  --run-url "https://example.test/run/1" --candidates "ISC-HT-1 ISC-HT-3")
echo "$body" | grep -q 'Accepté' || ko "comment ok sans Accepté"
echo "$body" | grep -q 'ISC-HT-1' || ko "comment sans case"
echo "$body" | grep -q 'abcdef1' || ko "comment sans SHA"
body=$(bash "$HT" comment-body --status refuse --isc ISC-HT-2 --sha abcdef1 \
  --run-url "https://example.test/run/1" --detail "case non human")
echo "$body" | grep -q 'Refus' || ko "comment refuse sans Refus"
ok "evidence + comment-body"

# --- 5. tick : clé absente / invalide / case non human / accept + sig invalide
ISATOOL=""
if command -v bun >/dev/null 2>&1; then
  # 1) lifeos cloné à côté (CI ci.yml)  2) fixture minimale du dépôt
  if [ -f "$root/lifeos/LIFEOS/TOOLS/ISATool.ts" ]; then
    ISATOOL="$root/lifeos/LIFEOS/TOOLS/ISATool.ts"
  elif [ -f "$here/fixtures/human-tick-isatool/ISATool.ts" ]; then
    ISATOOL="$here/fixtures/human-tick-isatool/ISATool.ts"
  fi
fi

if [ -n "$ISATOOL" ]; then
  KEY=$(openssl rand -hex 32)
  ev=$(bash "$HT" evidence --pr 7 --sha deadbee --run-url "https://example.test/runs/99" \
    --extra "preuve test lot A human-tick")

  # 5a. clé absente
  set +e
  env -u ISA_STAMP_KEY bash "$HT" tick --isa "$ISA" --isc ISC-HT-1 --evidence "$ev" \
    --isatool "$ISATOOL" >/dev/null 2>&1
  rc=$?
  set -e
  [ "$rc" -eq 3 ] || ko "clé absente : exit=$rc attendu 3"
  grep -q '\- \[ \] ISC-HT-1' "$ISA" || ko "clé absente a coché HT-1"
  ok "refus clé absente (exit 3, ISA inchangée)"

  # 5b. clé invalide
  set +e
  ISA_STAMP_KEY=not-hex bash "$HT" tick --isa "$ISA" --isc ISC-HT-1 --evidence "$ev" \
    --isatool "$ISATOOL" >/dev/null 2>&1
  rc=$?
  set -e
  [ "$rc" -eq 3 ] || ko "clé invalide : exit=$rc attendu 3"
  ok "refus clé invalide (exit 3)"

  # 5c. case non marquée [scope:human]
  set +e
  ISA_STAMP_KEY="$KEY" bash "$HT" tick --isa "$ISA" --isc ISC-HT-2 --evidence "$ev" \
    --isatool "$ISATOOL" >/dev/null 2>&1
  rc=$?
  set -e
  [ "$rc" -eq 4 ] || ko "non-human : exit=$rc attendu 4"
  grep -q '\- \[ \] ISC-HT-2' "$ISA" || ko "non-human a coché HT-2"
  ok "refus case non marquée [scope:human] (exit 4)"

  # 5d. accepté (HT-1)
  ISA_STAMP_KEY="$KEY" bash "$HT" tick --isa "$ISA" --isc ISC-HT-1 --evidence "$ev" \
    --isatool "$ISATOOL" --by "Papa Diop test"
  grep -q '\- \[x\] ISC-HT-1' "$ISA" || ko "accepté : HT-1 non cochée"
  grep -q 'human-sig:hmac-sha256:' "$ISA" || ko "accepté : signature absente"
  ok "accepté : human-tick + human-verify ISC-HT-1"

  # 5e. signature invalide (tamper Verification puis human-verify)
  # Copie pour vérifier sans casser la fixture cochée
  cp "$ISA" "$tmp/ISA-tampered.md"
  # Remplace le hex de signature par des zéros (garde la forme)
  python3 - <<'PY' "$tmp/ISA-tampered.md"
import re, sys
p = sys.argv[1]
t = open(p).read()
t2, n = re.subn(r"(human-sig:hmac-sha256:)[0-9a-f]{64}", r"\1" + ("0" * 64), t, count=1)
assert n == 1, n
open(p, "w").write(t2)
PY
  set +e
  ISA_STAMP_KEY="$KEY" bun "$ISATOOL" human-verify "$tmp/ISA-tampered.md" --isc ISC-HT-1 >/dev/null 2>&1
  rc=$?
  set -e
  [ "$rc" -eq 2 ] || ko "signature invalide : exit=$rc attendu 2"
  ok "refus signature invalide (human-verify exit 2)"
else
  echo "SKIP tick ISATool (bun/ISATool indisponible) — authorize/parse/candidates couverts"
fi

# --- 6. mauvais auteur déjà couvert ; rappeler le contrat workflow -------------
grep -q "github.actor == 'LordThiouk'" "$WF" || grep -q 'LordThiouk' "$WF" || ko "garde acteur absente du YAML"
ok "contrat auteur LordThiouk présent dans le workflow"

echo "PASS human-tick-pr-test"
