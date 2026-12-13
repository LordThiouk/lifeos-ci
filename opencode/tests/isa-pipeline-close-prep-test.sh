#!/usr/bin/env bash
# Tests close-prep déterministe (0 LLM).
#   opencode/tests/isa-pipeline-close-prep-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

CP="$root/isa-pipeline-close-prep.sh"
chmod +x "$CP"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ISA fixture : 1 feature, toutes cases cochées, 0 human.
mkdir -p "$tmp/repo"
cat > "$tmp/ISA.md" <<'EOF'
# ISA demo

## Features

### F1 · demo

- [x] ISC-1 — done
- [x] ISC-2 — done
- [x] ISC-3 — done
EOF

state_ok="$tmp/state-ok.json"
printf '%s\n' '{"head_sha":"abc","max_global":"PASS","close_prep":"PENDING","vera":{"status":"PASS"},"serena":{"status":"PASS"},"features":{}}' > "$state_ok"

out=$(bash "$CP" check --isa "$tmp/ISA.md" --state "$state_ok")
[ "$out" = ok ] || ko "check ok attendu : $out"
ok "check préconditions OK"

# max_global manquant → refuse
state_bad="$tmp/state-bad.json"
printf '%s\n' '{"max_global":"PENDING","close_prep":"PENDING"}' > "$state_bad"
set +e
out=$(bash "$CP" check --isa "$tmp/ISA.md" --state "$state_bad")
rc=$?
set -e
[ "$rc" = 3 ] || ko "refuse max_global rc=3 attendu (vu $rc)"
echo "$out" | grep -q 'refuse:max_global' || ko "refuse max_global : $out"
ok "check refuse max_global!=PASS"

# ISC ouverte → refuse
cat > "$tmp/ISA-open.md" <<'EOF'
# ISA

## Features

### F1 · x

- [ ] ISC-1 — open
- [x] ISC-2 — done
- [x] ISC-3 — done
EOF
set +e
out=$(bash "$CP" check --isa "$tmp/ISA-open.md" --state "$state_ok")
rc=$?
set -e
[ "$rc" = 3 ] || ko "refuse isc_open rc=3"
echo "$out" | grep -q 'refuse:isc_open' || ko "refuse isc_open : $out"
ok "check refuse ISC ouvertes"

# ISC ouverte [scope:phase-2 — raison] (DROPPED) → OK (exclu, aligné #101)
cat > "$tmp/ISA-phase2.md" <<'EOF'
# ISA

## Features

### F1 · x

- [x] ISC-1 — done
- [ ] ISC-6: [DROPPED 2026-11-26 — reporté] [scope:phase-2 — reporté, décision Papa du 11/11]
- [ ] ISC-10: [DROPPED 2026-11-26 — reporté] [scope:phase-2 — reporté, décision Papa du 11/11]
- [x] ISC-3 — done
EOF
out=$(bash "$CP" check --isa "$tmp/ISA-phase2.md" --state "$state_ok")
[ "$out" = ok ] || ko "phase-2 DROPPED ouverts doivent passer : $out"
ok "check OK ISC DROPPED [scope:phase-2] ouverts"

# ISC ouverte [scope:deferred — raison] → OK
cat > "$tmp/ISA-deferred.md" <<'EOF'
# ISA

## Features

### F1 · x

- [x] ISC-1 — done
- [ ] ISC-99: plus tard [scope:deferred — acte Papa hors build]
- [x] ISC-3 — done
EOF
out=$(bash "$CP" check --isa "$tmp/ISA-deferred.md" --state "$state_ok")
[ "$out" = ok ] || ko "deferred ouvert doit passer : $out"
ok "check OK [scope:deferred] ouvert"

# [scope:phase-2] sans raison (≥3) → marqueur inopérant → refuse
cat > "$tmp/ISA-phase2-bad.md" <<'EOF'
# ISA

## Features

### F1 · x

- [x] ISC-1 — done
- [ ] ISC-6: tombstone [scope:phase-2]
- [x] ISC-3 — done
EOF
set +e
out=$(bash "$CP" check --isa "$tmp/ISA-phase2-bad.md" --state "$state_ok")
rc=$?
set -e
[ "$rc" = 3 ] || ko "phase-2 sans raison doit refuser (rc=$rc)"
echo "$out" | grep -q 'refuse:isc_open' || ko "phase-2 invalide : $out"
ok "check refuse [scope:phase-2] sans raison"

# Remaining Work mentionne ISC-… en prose → ne compte PAS comme claim ouverte
cat > "$tmp/ISA-remaining.md" <<'EOF'
# ISA

## Features

### F1 · x

- [x] ISC-1 — done
- [ ] ISC-6: [DROPPED] [scope:phase-2 — reporté, décision Papa du 11/11]
- [x] ISC-3 — done

## Remaining Work

- [ ] Relire la part DEFERRED par station (ISC-8, ISC-36) — chemin humain.
- [ ] Gel du corpus 24 h complet.
EOF
out=$(bash "$CP" check --isa "$tmp/ISA-remaining.md" --state "$state_ok")
[ "$out" = ok ] || ko "Remaining Work ne doit pas compter comme ISC ouverte : $out"
ok "check OK malgré Remaining Work citant ISC-…"

# already-done
state_done="$tmp/state-done.json"
printf '%s\n' '{"max_global":"PASS","close_prep":"DONE"}' > "$state_done"
out=$(bash "$CP" check --isa "$tmp/ISA.md" --state "$state_done")
[ "$out" = already-done ] || ko "already-done : $out"
ok "check already-done"

# run --dry-run (mock dash via GH_BIN inutilisé si dry sur dash ; dry-run dash n'appelle pas gh)
# isa-pipeline-dashboard upsert --dry-run n'a pas besoin de réseau.
state_run="$tmp/state-run.json"
cp "$state_ok" "$state_run"
recap="$tmp/recap.md"
out=$(bash "$CP" run \
  --isa "$tmp/ISA.md" \
  --state "$state_run" \
  --repo LordThiouk/antenly \
  --pr 1 \
  --branch feat/demo \
  --head-sha abc \
  --out-recap "$recap" \
  --dry-run)
echo "$out" | grep -q 'status=ok' || ko "run dry status=ok : $out"
echo "$out" | grep -q 'llm=false' || ko "llm=false attendu"
[ -f "$recap" ] || ko "récap manquant"
grep -q 'llm | `false`' "$recap" || ko "récap llm false"
# dry-run ne doit PAS écrire close_prep=DONE sur le state
close=$(jq -r '.close_prep' "$state_run")
[ "$close" = PENDING ] || ko "dry-run ne doit pas muter state (vu $close)"
ok "run --dry-run récap + llm=false sans muter state"

# run réel (mute state) — mock gh via PR_REVIEW_GH (upsert-dashboard)
mkdir -p "$tmp/store"
: > "$tmp/gh.log"
cat > "$tmp/mock-gh" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "${PR_REVIEW_GH_LOG:?}"
args=("$@")
method=GET
path=""
body_from_stdin=0
i=0
while [ "$i" -lt "${#args[@]}" ]; do
  case "${args[$i]}" in
    -X) method=${args[$((i + 1))]-}; i=$((i + 2)); continue ;;
    --jq) i=$((i + 2)); continue ;;
    -F)
      val=${args[$((i + 1))]-}
      case "$val" in body=@-) body_from_stdin=1 ;; esac
      i=$((i + 2)); continue
      ;;
    repos/*) path=${args[$i]}; i=$((i + 1)); continue ;;
    *) i=$((i + 1)); continue ;;
  esac
done
[ "$body_from_stdin" -eq 1 ] && cat > "${PR_REVIEW_LAST_BODY:?}"
store=${PR_REVIEW_STORE:?}
mkdir -p "$store"
case "$method:$path" in
  GET:repos/*/issues/*/comments*) printf '[]\n' ;;
  POST:repos/*/issues/*/comments)
    printf '%s\n' '{"id":501,"html_url":"https://example.test/c/501","action":"created"}'
    ;;
  *) echo "mock-gh unhandled $method $path" >&2; exit 2 ;;
esac
MOCK
chmod +x "$tmp/mock-gh"
export PR_REVIEW_GH="$tmp/mock-gh" PR_REVIEW_GH_LOG="$tmp/gh.log"
export PR_REVIEW_STORE="$tmp/store" PR_REVIEW_LAST_BODY="$tmp/last-body"
export GH_TOKEN=fake
state_live="$tmp/state-live.json"
cp "$state_ok" "$state_live"
out=$(bash "$CP" run \
  --isa "$tmp/ISA.md" \
  --state "$state_live" \
  --repo LordThiouk/antenly \
  --pr 42 \
  --branch feat/demo \
  --head-sha abcdef \
  --out-recap "$tmp/recap2.md")
echo "$out" | grep -q 'status=ok' || ko "run live : $out"
close=$(jq -r '.close_prep' "$state_live")
[ "$close" = DONE ] || ko "close_prep DONE attendu (vu $close)"
next=$(jq -r '.next_step' "$state_live")
[ "$next" = done ] || ko "next_step=done (vu $next)"
ok "run mute state close_prep=DONE"

# branche interdite
if bash "$CP" run \
  --isa "$tmp/ISA.md" --state "$state_ok" \
  --repo LordThiouk/antenly --pr 1 --branch main \
  --dry-run >/dev/null 2>&1; then
  ko "main doit être refusé"
fi
ok "run refuse main"

echo "PASS isa-pipeline-close-prep-test"
