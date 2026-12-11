#!/usr/bin/env bash
# Tests du planificateur Max parallèle (lot D). Aucun réseau.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
plan="$root/max-parallel-plan.sh"
comment="$root/pr-review-comment.sh"
vv="$root/verify-verdict.sh"
fail() { echo "FAIL: $*" >&2; exit 1; }
[ -x "$plan" ] || chmod +x "$plan" "$comment"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/ISA.md" <<'EOF'
## Features

### F1 · Alpha

- [ ] ISC-A1: claim a1 [app: x]
- [ ] ISC-A2: claim a2 [app: x]

### F2 · Beta

- [ ] ISC-B1: claim b1 [app: x]
- [ ] ISC-B2: claim b2 [app: x]

### F3 · Gamma

- [ ] ISC-C1: claim c1 [app: x]
- [ ] ISC-C2: claim c2 [app: x]
EOF

mkdir -p "$tmp/repo"
cp "$tmp/ISA.md" "$tmp/repo/ISA.md"
git -C "$tmp/repo" init -q
git -C "$tmp/repo" add ISA.md
git -C "$tmp/repo" -c user.name=t -c user.email=t@t commit -q -m init

# Matrix F1,F2,F3 → 3 cellules Max (1/feature)
json=$("$plan" matrix --isa "$tmp/ISA.md" --features "F1,F2,F3" --json)
count=$(printf '%s' "$json" | jq '.matrix | length')
[ "$count" = 3 ] || fail "attendu 3 cellules Max, got $count"
agents=$(printf '%s' "$json" | jq -r '[.matrix[].agent] | unique | join(",")')
[ "$agents" = "max" ] || fail "agents=$agents"
suf=$(printf '%s' "$json" | jq -r '.matrix[] | select(.feature=="F1") | .job_suffix')
[ "$suf" = "F1-max" ] || fail "job_suffix F1=$suf"

# Groupes F1+F2 : job_suffix sans « + »
gjson=$("$plan" matrix --isa "$tmp/ISA.md" --features "F1+F2,F3" --json)
gsuf=$(printf '%s' "$gjson" | jq -r '.matrix[] | select(.feature=="F1+F2") | .job_suffix')
printf '%s' "$gsuf" | grep -Eq '^[A-Za-z0-9._-]{1,64}$' || fail "job_suffix invalide: $gsuf"
printf '%s' "$gsuf" | grep -q '+' && fail "job_suffix contient +: $gsuf"
printf '%s' "$gsuf" | grep -q 'F1_F2' || fail "attendu F1_F2 dans $gsuf"

cache="$tmp/cache"
mkdir -p "$cache"
h1=$("$root/isa-features.sh" hash "$tmp/ISA.md" --feature F1 --repo "$tmp/repo")
h2=$("$root/isa-features.sh" hash "$tmp/ISA.md" --feature F2 --repo "$tmp/repo")
h3=$("$root/isa-features.sh" hash "$tmp/ISA.md" --feature F3 --repo "$tmp/repo")

# F2+F3 PASS ; F1 BLOCK → all-pass=no ; global doit SKIP
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --role max \
  --files-hash "$h1" --verdict BLOCK --reason "max fail F1" --sha deadbeef --model m >/dev/null
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F2 --role max \
  --files-hash "$h2" --verdict PASS --sha deadbeef --model m >/dev/null
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F3 --role max \
  --files-hash "$h3" --verdict PASS --sha deadbeef --model m >/dev/null

v1=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --repo "$tmp/repo")
v2=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F2 --repo "$tmp/repo")
v3=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F3 --repo "$tmp/repo")
[ "$v1" = BLOCK ] || fail "F1 Max devrait BLOCK, got $v1"
[ "$v2" = PASS ] || fail "F2 Max devrait PASS, got $v2"
[ "$v3" = PASS ] || fail "F3 Max devrait PASS, got $v3"

all=$("$plan" all-pass --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" --features "F1,F2,F3")
[ "$all" = no ] || fail "all-pass devrait no, got $all"

blocked=$("$plan" blocked-features --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" --features "F1,F2,F3")
[ "$blocked" = "F1" ] || fail "blocked=$blocked (attendu F1 seul — autres gardent PASS)"

# Hash ISC inchangé → F2/F3 PASS conservés
v2b=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F2 --repo "$tmp/repo")
[ "$v2b" = PASS ] || fail "F2 PASS non conservé"

table=$("$plan" recap-table --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" \
  --features "F1,F2,F3" --sha deadbeef --global SKIP)
printf '%s\n' "$table" | grep -q 'Max global' || fail "table sans Max global"
printf '%s\n' "$table" | grep -q 'SKIP' || fail "attendu SKIP global quand feature BLOCK"
printf '%s\n' "$table" | grep -Fq '| `F1` |' || fail "F1 absent du tableau"

# Tous PASS → all-pass=yes ; global peut tourner
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --role max \
  --files-hash "$h1" --verdict PASS --sha deadbeef --model m >/dev/null
all2=$("$plan" all-pass --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" --features "F1,F2,F3")
[ "$all2" = yes ] || fail "all-pass devrait yes, got $all2"
# Interim collect (fr-max-parallel) : all PASS → --global PENDING avant Max global
table_pending=$("$plan" recap-table --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" \
  --features "F1,F2,F3" --sha deadbeef --global PENDING)
printf '%s\n' "$table_pending" | grep -q 'PENDING' || fail "attendu PENDING global (chemin all-pass avant Max global)"
table2=$("$plan" recap-table --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" \
  --features "F1,F2,F3" --sha deadbeef --global PASS)
printf '%s\n' "$table2" | grep -q '\*\*PASS\*\*' || fail "attendu PASS global"

# Commentaires dry-run Max
body=$("$comment" post-cell --repo LordThiouk/antenly --pr 97 --feature F1 --role Max \
  --sha deadbeef --model m-test --verdict BLOCK --blocking "max fail" --kind max --dry-run)
printf '%s\n' "$body" | grep -q 'Max parallèle' || fail "cell Max title absent"
printf '%s\n' "$body" | grep -q 'lot D' || fail "lot D absent"

printf '%s\n' "$table" > "$tmp/table.md"
"$comment" post-recap --repo LordThiouk/antenly --pr 97 --sha deadbeef \
  --table-file "$tmp/table.md" --kind max --dry-run | grep -q 'Max parallèle — récapitulatif' \
  || fail "recap Max dry-run"

# Workflows
wf="$root/../.github/workflows"
mp="$wf/fr-max-parallel.yml"
[ -f "$mp" ] || fail "fr-max-parallel.yml absent"
grep -q 'max-parallel:' "$mp" || fail "max-parallel manquant"
grep -q 'reject_cache_hit: true' "$mp" || fail "reject_cache_hit manquant"
grep -q 'no_cache: true' "$mp" || fail "no_cache manquant"
grep -q 'read_only_target: true' "$mp" || fail "read_only Max feature manquant"
grep -q 'max_global:' "$mp" || fail "job max_global manquant"
grep -q 'all_pass' "$mp" || fail "all_pass manquant"
grep -q 'pr-review-comment.sh' "$mp" || fail "comment helper manquant"
if grep -E '^\s+model:' "$mp" | grep -v 'description' | grep -q .; then
  fail "model ne doit pas être passé aux runs max-parallel"
fi
grep -q 'read_only_target:' "$wf/fr-close-max.yml" || fail "fr-close-max sans read_only_target"
# Job max_parallel (not an inputs.* knob) : branche fr-max-parallel.yml
grep -q 'uses: ./.github/workflows/fr-max-parallel.yml' "$wf/fr-fullrun.yml" \
  || fail "fr-fullrun sans appel fr-max-parallel.yml"
grep -q "only == 'max-parallel'" "$wf/fr-fullrun.yml" || fail "fr-fullrun without only=max-parallel gate"
grep -q 'state_branch="max/' "$wf/_agent-run.yml" || fail "_agent-run sans branche max/"
grep -q 'jobs.collect.outputs.status' "$mp" || fail "fr-max-parallel sans output status"
grep -q 'status=ok' "$mp" || fail "collect sans status=ok"
grep -q 'MAX_FEATURE_RESULT' "$mp" || fail "collect sans porte max_feature.result"
grep -q 'needs.max_feature.result' "$mp" || fail "max_global sans garde max_feature.result"
grep -q 'RUN_GLOBAL' "$mp" || fail "collect sans RUN_GLOBAL (SKIP si run_global=false)"

# all-pass ne doit PAS échouer ouvert (fail-open → yes) sur feature/ISA invalide
if "$plan" all-pass --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" --features BAD >/dev/null 2>"$tmp/all-pass.err"; then
  fail "all-pass BAD aurait dû échouer (pas yes)"
fi
grep -qi 'feature invalide\|resolve_features\|blocked-features' "$tmp/all-pass.err" \
  || fail "all-pass BAD : message d'erreur attendu"
ap_missing_rc=0
ap_missing=$("$plan" all-pass --cache-dir "$cache" --isa /tmp/does-not-exist-lot-d.md \
  --repo "$tmp/repo" --features F1 2>"$tmp/all-pass2.err") || ap_missing_rc=$?
# Jamais fail-open : rc≠0 ou « no » — jamais « yes » sur ISA absente.
[ "$ap_missing_rc" -ne 0 ] || [ "$ap_missing" = no ] \
  || fail "all-pass ISA absente ne doit jamais yes (got rc=$ap_missing_rc out=$ap_missing)"

# BLOCK F1 seul → retry ne liste que F1
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --role max \
  --files-hash "$h1" --verdict BLOCK --reason "again" --sha deadbeef --model m >/dev/null
blocked2=$("$plan" blocked-features --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" --features "F1,F2,F3")
[ "$blocked2" = "F1" ] || fail "retry ne doit lister que F1, got $blocked2"

echo "PASS max-parallel-plan-test"
