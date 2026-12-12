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

# --- Wiring _agent-run ---
wf=$(cd "$root/.." && pwd)/.github/workflows/_agent-run.yml
grep -Fq 'max-global-preflight-gate.sh' "$wf" || ko "_agent-run doit appeler la porte"
grep -Fq 'PREFLIGHT_FEATURE' "$wf" || ko "PREFLIGHT_FEATURE manquant"
ok "_agent-run branche la porte quand feature=\"\" + PREFLIGHT_FEATURE"

echo "PASS max-global-preflight-gate-test"
