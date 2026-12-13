#!/usr/bin/env bash
# Tests unitaires routeur ISA pipeline (lot P1) — chaque transition + stops.
# Aucun réseau. Aucun LLM.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

R="$root/isa-pipeline-router.sh"
[ -x "$R" ] || chmod +x "$R" "$root/isa-pipeline-dashboard.sh" "$root/pr-review-comment.sh" \
  "$root/human-tick-pr.sh" "$root/isa-features.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ISA fixture 3 features (≥3 ISC chacune pour éviter fusion), 1 human
ISA="$tmp/ISA.md"
cat > "$ISA" <<'EOF'
## Features

### F1 · Alpha

- [x] ISC-A1: claim a1 [app: x]
- [x] ISC-A2: claim a2 [app: x]
- [ ] ISC-A3: claim a3 [app: x]

### F2 · Beta

- [x] ISC-B1: claim b1 [app: x]
- [x] ISC-B2: claim b2 [app: x]
- [ ] ISC-B3: claim b3 [app: x]

### F3 · Gamma human

- [ ] ISC-C1: claim c1 [app: x]
- [ ] ISC-C2: claim c2 [app: x]
- [ ] ISC-C3: Papa ratifie. [scope:human — ratification Papa démo pipeline]
EOF

mkdir -p "$tmp/repo"
cp "$ISA" "$tmp/repo/ISA.md"
git -C "$tmp/repo" init -q
git -C "$tmp/repo" add ISA.md
git -C "$tmp/repo" -c user.name=t -c user.email=t@t commit -q -m init
HEAD=$(git -C "$tmp/repo" rev-parse HEAD)

write_state() {
  # $1 = path ; reste = JSON body
  local path=$1
  shift
  printf '%s\n' "$@" > "$path"
}

expect_next() {
  # expect_next STATEFILE WANT [extra router args…]
  # stdout = JSON seul ; messages OK/FAIL sur stderr via ok/ko.
  local st=$1 want=$2
  shift 2
  local out
  out=$("$R" decide --isa "$ISA" --state "$st" --branch feature/p1 \
    --repo-dir "$tmp/repo" --head-sha "$HEAD" --max-parallel 2 "$@")
  local got
  got=$(printf '%s' "$out" | jq -r '.next_step')
  [ "$got" = "$want" ] || ko "attendu next_step=$want got=$got :: $out"
  printf '%s' "$out" | jq -e '.llm == false' >/dev/null || ko "llm devrait être false"
  local mp
  mp=$(printf '%s' "$out" | jq -r '.max_parallel')
  [ "$mp" = 2 ] || ko "max_parallel défaut/entrée = 2, got $mp"
  ok "next_step=$want" >&2
  printf '%s\n' "$out"
}

# --- 0. branche interdite ---
write_state "$tmp/s0.json" '{"vera":{"status":"PENDING"}}'
set +e
"$R" decide --isa "$ISA" --state "$tmp/s0.json" --branch main >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -eq 2 ] || ko "branche main devrait exit 2, got $rc"
ok "branche interdite → exit 2"

# --- 1. vera ---
write_state "$tmp/s1.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"PENDING"},serena:{status:"PENDING"},features:{},max_global:"PENDING",close_prep:"PENDING"}')"
expect_next "$tmp/s1.json" vera >/dev/null

# --- 2. serena (vera PASS au HEAD) ---
write_state "$tmp/s2.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PENDING"},features:{},max_global:"PENDING"}')"
expect_next "$tmp/s2.json" serena >/dev/null

# --- 3. vera invalidé si sha ≠ HEAD ---
write_state "$tmp/s3.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"PASS",sha:"deadbeef"},serena:{status:"PASS",sha:"deadbeef"},features:{}}')"
expect_next "$tmp/s3.json" vera >/dev/null

# --- 3b. vera PASS avec sha vide invalidé si head_sha fourni ---
write_state "$tmp/s3b.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"PASS",sha:""},serena:{status:"PASS",sha:$h},features:{}}')"
expect_next "$tmp/s3b.json" vera >/dev/null
ok "vera PASS sans sha → PENDING (ancre HEAD)"

# --- 4. build-parallel ---
feat_pending='{"build":"PENDING","code_review":"PENDING","silas":"PENDING","forge":"PENDING","max":"PENDING","retries":0}'
write_state "$tmp/s4.json" "$(jq -nc --arg h "$HEAD" --argjson fp "$feat_pending" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PENDING"}')"
out=$(expect_next "$tmp/s4.json" build-parallel)
printf '%s' "$out" | jq -e '.features | length >= 1' >/dev/null || ko "build features vides"
ok "build-parallel cible des features"

# --- 5. verify-parallel (build PASS, verify incomplet) ---
feat_built='{"build":"PASS","code_review":"PASS","silas":"PENDING","forge":"PENDING","max":"PENDING","retries":0}'
write_state "$tmp/s5.json" "$(jq -nc --arg h "$HEAD" --argjson fp "$feat_built" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PENDING"}')"
expect_next "$tmp/s5.json" verify-parallel >/dev/null

# --- 6. max-parallel ---
feat_ver='{"build":"PASS","code_review":"PASS","silas":"PASS","forge":"PASS","max":"PENDING","retries":0}'
write_state "$tmp/s6.json" "$(jq -nc --arg h "$HEAD" --argjson fp "$feat_ver" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PENDING"}')"
expect_next "$tmp/s6.json" max-parallel >/dev/null

# --- 7. pause-human AVANT max-global (human ouvert, Max/feature PASS) ---
feat_max='{"build":"PASS","code_review":"PASS","silas":"PASS","forge":"PASS","max":"PASS","retries":0}'
write_state "$tmp/s7.json" "$(jq -nc --arg h "$HEAD" --argjson fp "$feat_max" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PENDING"}')"
out=$(expect_next "$tmp/s7.json" pause-human)
printf '%s' "$out" | jq -e '.extras.human_iscs | index("ISC-C3")' >/dev/null \
  || ko "human ISC-C3 attendu avant max-global : $out"
ok "pause-human avant max-global (human ouvert)"

# --- 7b. max-global (plus de human ouvert) ---
ISA_NOH="$tmp/ISA-nohuman.md"
cat > "$ISA_NOH" <<'EOF'
## Features

### F1 · Alpha

- [x] ISC-A1: a1 [app: x]
- [x] ISC-A2: a2 [app: x]
- [ ] ISC-A3: a3 [app: x]

### F2 · Beta

- [x] ISC-B1: b1 [app: x]
- [x] ISC-B2: b2 [app: x]
- [ ] ISC-B3: b3 [app: x]

### F3 · Gamma

- [x] ISC-C1: c1 [app: x]
- [x] ISC-C2: c2 [app: x]
- [ ] ISC-C3: c3 [app: x]
EOF
cp "$ISA_NOH" "$tmp/repo/ISA.md"
git -C "$tmp/repo" add ISA.md
git -C "$tmp/repo" -c user.name=t -c user.email=t@t commit -q -m 'no human'
HEAD_NOH=$(git -C "$tmp/repo" rev-parse HEAD)
write_state "$tmp/s7b.json" "$(jq -nc --arg h "$HEAD_NOH" --argjson fp "$feat_max" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PENDING"}')"
out=$("$R" decide --isa "$ISA_NOH" --state "$tmp/s7b.json" --branch feature/p1 \
  --repo-dir "$tmp/repo" --head-sha "$HEAD_NOH" --max-parallel 2)
[ "$(printf '%s' "$out" | jq -r '.next_step')" = max-global ] || ko "max-global sans human : $out"
ok "max-global quand aucun human ouvert"
# Restaure ISA avec human pour les tests suivants
cp "$ISA" "$tmp/repo/ISA.md"
git -C "$tmp/repo" add ISA.md
git -C "$tmp/repo" -c user.name=t -c user.email=t@t commit -q -m 'restore human'
HEAD=$(git -C "$tmp/repo" rev-parse HEAD)

# --- 8. pause-human (tout auto PASS y compris max-global, human ouvert, ISA pas 100%) ---
write_state "$tmp/s8.json" "$(jq -nc --arg h "$HEAD" --argjson fp "$feat_max" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PASS"}')"
out=$(expect_next "$tmp/s8.json" pause-human)
printf '%s' "$out" | jq -e '.extras.human_iscs | index("ISC-C3")' >/dev/null \
  || ko "human ISC-C3 attendu dans extras : $out"
ok "pause-human expose ISC-C3"

# --- 9. close-prep (ISA 100 %, plus de human) ---
ISA100="$tmp/ISA100.md"
cat > "$ISA100" <<'EOF'
## Features

### F1 · Alpha

- [x] ISC-A1: a1 [app: x]
- [x] ISC-A2: a2 [app: x]
- [x] ISC-A3: a3 [app: x]

### F2 · Beta

- [x] ISC-B1: b1 [app: x]
- [x] ISC-B2: b2 [app: x]
- [x] ISC-B3: b3 [app: x]

### F3 · Gamma

- [x] ISC-C1: c1 [app: x]
- [x] ISC-C2: c2 [app: x]
- [x] ISC-C3: c3 [app: x]
EOF
cp "$ISA100" "$tmp/repo/ISA.md"
git -C "$tmp/repo" add ISA.md
git -C "$tmp/repo" -c user.name=t -c user.email=t@t commit -q -m 'all checked'
HEAD100=$(git -C "$tmp/repo" rev-parse HEAD)
write_state "$tmp/s9.json" "$(jq -nc --arg h "$HEAD100" --argjson fp "$feat_max" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PASS",close_prep:"PENDING"}')"
out=$("$R" decide --isa "$ISA100" --state "$tmp/s9.json" --branch feature/p1 \
  --repo-dir "$tmp/repo" --head-sha "$HEAD100" --max-parallel 2)
[ "$(printf '%s' "$out" | jq -r '.next_step')" = close-prep ] || ko "close-prep attendu : $out"
ok "close-prep (déterministe, llm=false)"

# --- 9b. close-prep avec ISC DROPPED [scope:phase-2] encore ouvertes (≥3 ISC/feat) ---
ISA_P2="$tmp/ISA-phase2.md"
cat > "$ISA_P2" <<'EOF'
## Features

### F1 · Alpha

- [x] ISC-A1: a1 [app: x]
- [x] ISC-A2: a2 [app: x]
- [ ] ISC-6: [DROPPED — phase 2] [scope:phase-2 — reporté, décision Papa du 11/11]

### F2 · Beta

- [x] ISC-B1: b1 [app: x]
- [x] ISC-B2: b2 [app: x]
- [ ] ISC-10: [DROPPED — phase 2] [scope:phase-2 — reporté, décision Papa du 11/11]

### F3 · Gamma

- [x] ISC-C1: c1 [app: x]
- [x] ISC-C2: c2 [app: x]
- [x] ISC-C3: c3 [app: x]
EOF
cp "$ISA_P2" "$tmp/repo/ISA.md"
git -C "$tmp/repo" add ISA.md
git -C "$tmp/repo" -c user.name=t -c user.email=t@t commit -q -m 'phase2 dropped open'
HEADP2=$(git -C "$tmp/repo" rev-parse HEAD)
write_state "$tmp/s9b.json" "$(jq -nc --arg h "$HEADP2" --argjson fp "$feat_max" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PASS",close_prep:"PENDING"}')"
out=$("$R" decide --isa "$ISA_P2" --state "$tmp/s9b.json" --branch feature/p1 \
  --repo-dir "$tmp/repo" --head-sha "$HEADP2" --max-parallel 2)
[ "$(printf '%s' "$out" | jq -r '.next_step')" = close-prep ] \
  || ko "close-prep avec phase-2 ouverts attendu : $out"
ok "close-prep OK malgré ISC DROPPED [scope:phase-2] ouvertes"

# --- 10. stop-quota / stop-timeout / stop-oom (P4) ---
write_state "$tmp/s10.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,last_stop:"quota",vera:{status:"PASS",sha:$h}}')"
# Restaure ISA originale pour les tests suivants qui n'utilisent que l'état
cp "$ISA" "$tmp/repo/ISA.md"
expect_next "$tmp/s10.json" stop-quota >/dev/null

write_state "$tmp/s10b.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,last_stop:"timeout",vera:{status:"PASS",sha:$h}}')"
expect_next "$tmp/s10b.json" stop-timeout >/dev/null

write_state "$tmp/s10b2.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,last_stop:"137",vera:{status:"PASS",sha:$h}}')"
expect_next "$tmp/s10b2.json" stop-oom >/dev/null

write_state "$tmp/s10c.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"QUOTA"}}')"
expect_next "$tmp/s10c.json" stop-quota >/dev/null

write_state "$tmp/s10d.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"TIMEOUT"}}')"
expect_next "$tmp/s10d.json" stop-timeout >/dev/null

write_state "$tmp/s10e.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"OOM"}}')"
expect_next "$tmp/s10e.json" stop-oom >/dev/null
ok "stops P4 : quota / timeout / oom distincts"

# --- 11. stop-retry-cap (retries >= 2 + BLOCK) ---
feat_cap='{"build":"BLOCK","code_review":"PENDING","silas":"PENDING","forge":"PENDING","max":"PENDING","retries":2}'
feat_ok='{"build":"PASS","code_review":"PASS","silas":"PASS","forge":"PASS","max":"PASS","retries":0}'
write_state "$tmp/s11.json" "$(jq -nc --arg h "$HEAD" --argjson fc "$feat_cap" --argjson fo "$feat_ok" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fc,"F2":$fo,"F3":$fo},max_global:"PENDING"}')"
out=$(expect_next "$tmp/s11.json" stop-retry-cap)
printf '%s' "$out" | jq -e '.features | index("F1")' >/dev/null || ko "F1 dans stop-retry-cap : $out"
ok "stop-retry-cap plafonne à 2"

# retries=1 + BLOCK → encore build-parallel (pas encore cap)
feat_r1='{"build":"BLOCK","code_review":"PENDING","silas":"PENDING","forge":"PENDING","max":"PENDING","retries":1}'
write_state "$tmp/s11b.json" "$(jq -nc --arg h "$HEAD" --argjson fc "$feat_r1" --argjson fo "$feat_ok" \
  '{head_sha:$h,vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fc,"F2":$fo,"F3":$fo}}')"
expect_next "$tmp/s11b.json" build-parallel >/dev/null

# --- 12. pipeline complete → done (P4) ---
write_state "$tmp/s12.json" "$(jq -nc --arg h "$HEAD100" --argjson fp "$feat_max" \
  '{head_sha:$h,close_prep:"DONE",vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fp,"F2":$fp,"F3":$fp},max_global:"PASS"}')"
out=$("$R" decide --isa "$ISA100" --state "$tmp/s12.json" --branch feature/p1 --head-sha "$HEAD100")
[ "$(printf '%s' "$out" | jq -r '.next_step')" = done ] || ko "complete → done : $out"
[ "$(printf '%s' "$out" | jq -r '.reason')" = pipeline-complete ] || ko "reason pipeline-complete : $out"
[ "$(printf '%s' "$out" | jq -r '.llm')" = false ] || ko "done llm=false"
ok "close_prep DONE → done (pipeline-complete, no-op)"

# --- 12b. stop-retry-cap gagne sur close_prep DONE (état incohérent) ---
write_state "$tmp/s12b.json" "$(jq -nc --arg h "$HEAD" --argjson fc "$feat_cap" --argjson fo "$feat_ok" \
  '{head_sha:$h,close_prep:"DONE",vera:{status:"PASS",sha:$h},serena:{status:"PASS",sha:$h},
    features:{"F1":$fc,"F2":$fo,"F3":$fo}}')"
expect_next "$tmp/s12b.json" stop-retry-cap >/dev/null
ok "stop-retry-cap avant close_prep DONE"

# --- 13. max_parallel réglable ---
write_state "$tmp/s13.json" "$(jq -nc --arg h "$HEAD" \
  '{head_sha:$h,vera:{status:"PENDING"}}')"
out=$("$R" decide --isa "$ISA" --state "$tmp/s13.json" --branch feature/p1 --max-parallel 3)
[ "$(printf '%s' "$out" | jq -r '.max_parallel')" = 3 ] || ko "max_parallel=3 non propagé"
[ "$(printf '%s' "$out" | jq -r '.next_step')" = vera ] || ko "vera attendu"
ok "max_parallel réglable en entrée"

echo "ALL ROUTER TRANSITIONS OK"
