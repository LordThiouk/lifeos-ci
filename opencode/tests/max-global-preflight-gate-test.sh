#!/usr/bin/env bash
# Porte fail-closed Max global (preflight_feature) — non-régression Bug A R1.
#   opencode/tests/max-global-preflight-gate-test.sh
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
G="$root/max-global-preflight-gate.sh"
[ -x "$G" ] || chmod +x "$G"

ok() { printf 'OK   %s\n' "$*"; }
ko() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mk_isa() {
  local path=$1
  cat >"$path" <<'EOF'
---
slug: gate-demo
---

## Features

### F1 · Smoke A

- [x] ISC-A1: fichier A

### F2 · Smoke B

- [x] ISC-B1: fichier B
- [x] ISC-H1: ratification [scope:human — tick Papa pour gate]

### F3 · Smoke C

- [x] ISC-C1: fichier C

## Claims

- [x] ANTI-1: ne pas merger

## Verification

- ISC-A1: ok [@abc1234]
- ISC-B1: ok [@abc1234]
- ISC-C1: ok [@abc1234]
- ANTI-1: ok [@abc1234]
- ISC-H1: HUMAIN — PR#1 — human-tick [human-sig:hmac-sha256:deadbeef]
EOF
}

# --- Couverture complète F1+F2+F3 OK ---
mk_isa "$tmp/ok.md"
bash "$G" check --isa "$tmp/ok.md" --preflight-feature 'F1+F2+F3' \
  || ko "ISA complète devrait passer"
ok "couverture F1+F2+F3 + claims closes → OK"

# --- Omet F3 → REFUS ---
if bash "$G" check --isa "$tmp/ok.md" --preflight-feature 'F1+F2' 2>"$tmp/err"; then
  ko "F1+F2 sans F3 doit refuser"
fi
grep -Fq 'omet feature' "$tmp/err" || ko "message omet feature attendu : $(cat "$tmp/err")"
ok "preflight_feature incomplet (F3 manquant) → REFUS"

# --- ISC ouverte hors union (F3) masquée si on ne gate pas — la porte refuse ---
sed 's/- \[x\] ISC-C1/- [ ] ISC-C1/' "$tmp/ok.md" >"$tmp/open-f3.md"
if bash "$G" check --isa "$tmp/open-f3.md" --preflight-feature 'F1+F2+F3' 2>"$tmp/err2"; then
  ko "ISC-C1 ouverte doit refuser"
fi
grep -Fq 'ISC-C1' "$tmp/err2" || ko "doit citer ISC-C1 : $(cat "$tmp/err2")"
ok "ISC ouverte (autre feature) → REFUS fail-closed"

# --- ANTI ouverte ---
sed 's/- \[x\] ANTI-1/- [ ] ANTI-1/' "$tmp/ok.md" >"$tmp/open-anti.md"
if bash "$G" check --isa "$tmp/open-anti.md" --preflight-feature 'F1+F2+F3' 2>"$tmp/err3"; then
  ko "ANTI ouverte doit refuser"
fi
grep -Fq 'ANTI-1' "$tmp/err3" || ko "doit citer ANTI-1"
ok "ANTI-* ouverte → REFUS"

# --- human ouvert ---
sed 's/- \[x\] ISC-H1/- [ ] ISC-H1/' "$tmp/ok.md" >"$tmp/open-h.md"
if bash "$G" check --isa "$tmp/open-h.md" --preflight-feature 'F1+F2+F3' 2>"$tmp/err4"; then
  ko "human ouvert doit refuser"
fi
grep -Fq 'scope:human' "$tmp/err4" || grep -Fq 'ISC-H1' "$tmp/err4" || ko "human : $(cat "$tmp/err4")"
ok "[scope:human] ouverte → REFUS"

# --- human coché sans human-sig ---
sed '/human-sig/d' "$tmp/ok.md" >"$tmp/nosig.md"
if bash "$G" check --isa "$tmp/nosig.md" --preflight-feature 'F1+F2+F3' 2>"$tmp/err5"; then
  ko "human sans sig doit refuser"
fi
grep -Fq 'human-sig' "$tmp/err5" || ko "sig manquant : $(cat "$tmp/err5")"
ok "[scope:human] cochée sans human-sig → REFUS"

# --- bold markdown claim ouverte ---
cat >"$tmp/bold.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
## Claims
- [ ] **ANTI-1**: ne pas merger
## Verification
- ISC-A1: ok [@abc1234]
EOF
if bash "$G" check --isa "$tmp/bold.md" --preflight-feature F1 2>"$tmp/err6"; then
  ko "ANTI bold ouverte doit refuser"
fi
grep -Fq 'ANTI-1' "$tmp/err6" || ko "bold ANTI : $(cat "$tmp/err6")"
ok "claim ouverte **ANTI-1** → REFUS"

# --- pas d'espace après ] ---
cat >"$tmp/nospace.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
## Claims
- [ ]ANTI-2: ne pas
## Verification
- ISC-A1: ok [@abc1234]
EOF
if bash "$G" check --isa "$tmp/nospace.md" --preflight-feature F1 2>"$tmp/err7"; then
  ko "ANTI sans espace doit refuser"
fi
grep -Fq 'ANTI-2' "$tmp/err7" || ko "nospace : $(cat "$tmp/err7")"
ok "claim ouverte - [ ]ANTI → REFUS"

# --- ## Features (suffixe) + union incomplète ---
cat >"$tmp/feat-suf.md" <<'EOF'
## Features (détail ISA)
### F1 · A
- [x] ISC-A1: ok
### F3 · C
- [x] ISC-C1: ok
## Verification
- ISC-A1: ok [@abc1234]
- ISC-C1: ok [@abc1234]
EOF
if bash "$G" check --isa "$tmp/feat-suf.md" --preflight-feature F1 2>"$tmp/err8"; then
  ko "Features (suffixe) F1 sans F3 doit refuser"
fi
grep -Fq 'omet feature' "$tmp/err8" || ko "suffixe Features : $(cat "$tmp/err8")"
ok "## Features (…)+omit F3 → REFUS"

# --- scope:human sur titre ### + sig placeholder ---
cat >"$tmp/hheading.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
### Human block [scope:human — tick Papa pour gate]
- [x] ISC-H9: ratification
## Verification
- ISC-A1: ok [@abc1234]
- ISC-H9: HUMAIN — fake [human-sig:pas-un-hmac]
EOF
if bash "$G" check --isa "$tmp/hheading.md" --preflight-feature F1 2>"$tmp/err9"; then
  ko "human-sig placeholder doit refuser"
fi
grep -Fq 'human-sig' "$tmp/err9" || ko "bad sig : $(cat "$tmp/err9")"
ok "[scope:human] sur ### + sig invalide → REFUS"

# --- grammaire LifeOS : * [ ] (astérisque) ---
cat >"$tmp/star.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
### F3 · C
* [ ] ISC-C1: encore ouvert
## Verification
- ISC-A1: ok [@abc1234]
EOF
if bash "$G" check --isa "$tmp/star.md" --preflight-feature 'F1+F3' 2>"$tmp/err10"; then
  ko "* [ ] ISC ouverte doit refuser"
fi
grep -Fq 'ISC-C1' "$tmp/err10" || ko "star list : $(cat "$tmp/err10")"
ok "claim ouverte * [ ] ISC-C1 → REFUS"

# --- phase-2 DROPPED ouvert : exclu (aligné FullRunPreflight / IsaFeatures) ---
cat >"$tmp/phase2.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
### F2 · Vocab
- [ ] ISC-6: [DROPPED — see Decisions 2026-11-11] [scope:phase-2 — décision Papa 2026-11-11]
### F3 · Sample
- [ ] ISC-10: [DROPPED — see Decisions 2026-11-11] [scope:phase-2 — décision Papa 2026-11-11]
## Verification
- ISC-A1: ok [@abc1234]
EOF
bash "$G" check --isa "$tmp/phase2.md" --preflight-feature 'F1+F2+F3' \
  || ko "ISC-6/10 phase-2 ouverts doivent passer"
ok "ISC DROPPED [scope:phase-2] ouverts → OK (exclus)"

# --- deferred ouvert : exclu ---
cat >"$tmp/deferred.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
- [ ] ISC-7: extension [scope:deferred — reporté à FR-09]
## Verification
- ISC-A1: ok [@abc1234]
EOF
bash "$G" check --isa "$tmp/deferred.md" --preflight-feature F1 \
  || ko "deferred ouvert doit passer"
ok "[scope:deferred] ouvert → OK (exclu)"

# --- Remaining Work faux positifs (Gel/Phase) : ignorés (pas d'ID claim LifeOS) ---
cat >"$tmp/remain.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
## Remaining Work
- [ ] Gel du corpus 24 h complet
- [ ] Phase 2 — publication artefact langue
- [ ] Relire la part DEFERRED
## Verification
- ISC-A1: ok [@abc1234]
EOF
bash "$G" check --isa "$tmp/remain.md" --preflight-feature F1 \
  || ko "Remaining Work hors ISC/ANTI ne doit pas refuser"
ok "Remaining Work (Gel/Phase/…) → ignoré"

# --- phase-2 sans raison : inopérant → REFUS ---
cat >"$tmp/p2bad.md" <<'EOF'
## Features
### F1 · A
- [x] ISC-A1: ok
- [ ] ISC-6: tombstone [scope:phase-2]
## Verification
- ISC-A1: ok [@abc1234]
EOF
if bash "$G" check --isa "$tmp/p2bad.md" --preflight-feature F1 2>"$tmp/err11"; then
  ko "phase-2 sans raison doit refuser"
fi
grep -Fq 'ISC-6' "$tmp/err11" || ko "phase-2 invalide : $(cat "$tmp/err11")"
ok "[scope:phase-2] sans raison → REFUS (marqueur inopérant)"

# --- Wiring _agent-run ---
wf=$(cd "$root/.." && pwd)/.github/workflows/_agent-run.yml
grep -Fq 'max-global-preflight-gate.sh' "$wf" || ko "_agent-run doit appeler la porte"
grep -Fq 'PREFLIGHT_FEATURE' "$wf" || ko "PREFLIGHT_FEATURE manquant"
ok "_agent-run branche la porte quand feature=\"\" + PREFLIGHT_FEATURE"

echo "PASS max-global-preflight-gate-test"
