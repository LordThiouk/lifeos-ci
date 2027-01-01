#!/usr/bin/env bash
# Tests du planificateur verify parallèle (lot C). Aucun réseau.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
plan="$root/verify-parallel-plan.sh"
comment="$root/pr-review-comment.sh"
vv="$root/verify-verdict.sh"
fail() { echo "FAIL: $*" >&2; exit 1; }
[ -x "$plan" ] || chmod +x "$plan" "$comment"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ISA démo 3 features atomiques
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

# Matrix explicite F1,F2,F3 → 9 cellules
json=$("$plan" matrix --isa "$tmp/ISA.md" --features "F1,F2,F3" --json)
count=$(printf '%s' "$json" | jq '.matrix | length')
[ "$count" = 9 ] || fail "attendu 9 cellules, got $count"
agents=$(printf '%s' "$json" | jq -r '[.matrix[].agent] | unique | sort | join(",")')
[ "$agents" = "code-review,forge-audit,silas" ] || fail "agents=$agents"

# max-parallel sémantique : 9 cellules, 3 rôles × 3 features
feats=$(printf '%s' "$json" | jq -r '.features | join(",")')
[ "$feats" = "F1,F2,F3" ] || fail "features=$feats"

# Groupes F1+F2 : job_suffix sans « + » (valide pour job_name GHA)
gjson=$("$plan" matrix --isa "$tmp/ISA.md" --features "F1+F2,F3" --json)
gsuf=$(printf '%s' "$gjson" | jq -r '.matrix[] | select(.feature=="F1+F2") | .job_suffix' | head -1)
printf '%s' "$gsuf" | grep -Eq '^[A-Za-z0-9._-]{1,64}$' || fail "job_suffix invalide: $gsuf"
printf '%s' "$gsuf" | grep -q '+' && fail "job_suffix contient encore +: $gsuf"
printf '%s' "$gsuf" | grep -q 'F1_F2' || fail "attendu slug F1_F2 dans $gsuf"

# Découverte par défaut (fusion <3 ISC) → un groupe ; suffixes slugifiés
djson=$("$plan" matrix --isa "$tmp/ISA.md" --json)
dcount=$(printf '%s' "$djson" | jq '.matrix | length')
[ "$dcount" -ge 3 ] || fail "défaut: attendu ≥3 cellules, got $dcount"
bad=$(printf '%s' "$djson" | jq -r '.matrix[].job_suffix' | grep -c '+' || true)
[ "$bad" = 0 ] || fail "défaut: job_suffix avec + ($bad)"

cache="$tmp/cache"
mkdir -p "$cache"
h1=$("$root/isa-features.sh" hash "$tmp/ISA.md" --feature F1 --repo "$tmp/repo")
h2=$("$root/isa-features.sh" hash "$tmp/ISA.md" --feature F2 --repo "$tmp/repo")
h3=$("$root/isa-features.sh" hash "$tmp/ISA.md" --feature F3 --repo "$tmp/repo")

# F2 et F3 : 3 PASS ; F1 : 2 PASS + 1 BLOCK → feature BLOCK
for role in code-review silas forge-audit; do
  "$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F2 --role "$role" \
    --files-hash "$h2" --verdict PASS --sha deadbeef --model "m-test" >/dev/null
  "$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F3 --role "$role" \
    --files-hash "$h3" --verdict PASS --sha deadbeef --model "m-test" >/dev/null
done
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --role code-review \
  --files-hash "$h1" --verdict PASS --sha deadbeef --model "m-test" >/dev/null
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --role silas \
  --files-hash "$h1" --verdict PASS --sha deadbeef --model "m-test" >/dev/null
"$vv" put --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --role forge-audit \
  --files-hash "$h1" --verdict BLOCK --reason "fail forge" --sha deadbeef --model "m-test" >/dev/null

v1=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F1 --repo "$tmp/repo")
v2=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F2 --repo "$tmp/repo")
v3=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F3 --repo "$tmp/repo")
[ "$v1" = BLOCK ] || fail "F1 devrait BLOCK (2/3), got $v1"
[ "$v2" = PASS ] || fail "F2 devrait PASS, got $v2"
[ "$v3" = PASS ] || fail "F3 devrait PASS, got $v3"

blocked=$("$plan" blocked-features --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" --features "F1,F2,F3")
[ "$blocked" = "F1" ] || fail "blocked=$blocked (attendu F1 seul)"

# Hash ISC inchangé → PASS conservé (relecture get)
v2b=$("$plan" feature-verdict --cache-dir "$cache" --isa "$tmp/ISA.md" --feature F2 --repo "$tmp/repo")
[ "$v2b" = PASS ] || fail "F2 PASS non conservé"

# Recap table
table=$("$plan" recap-table --cache-dir "$cache" --isa "$tmp/ISA.md" --repo "$tmp/repo" \
  --features "F1,F2,F3" --sha deadbeef)
printf '%s\n' "$table" | grep -q '| `F1` | PASS | PASS | BLOCK | \*\*BLOCK\*\*' \
  || fail "table F1 incorrecte: $table"
printf '%s\n' "$table" | grep -q '| `F2` | PASS | PASS | PASS | \*\*PASS\*\*' \
  || fail "table F2 incorrecte"

# Commentaires dry-run
body=$("$comment" post-cell --repo LordThiouk/antenly --pr 97 --feature F1 --role Forge \
  --sha deadbeef --model m-test --verdict BLOCK --blocking "fail forge" --dry-run)
printf '%s\n' "$body" | grep -q 'Fonctionnalité' || fail "cell body incomplet"
printf '%s\n' "$body" | grep -q 'fail forge' || fail "blocking absent"
printf '%s\n' "$body" | grep -q 'Forge' || fail "role absent"

printf '%s\n' "$table" > "$tmp/table.md"
"$comment" post-recap --repo LordThiouk/antenly --pr 97 --sha deadbeef \
  --table-file "$tmp/table.md" --dry-run | grep -q 'récapitulatif' \
  || fail "recap dry-run"

# Workflows : présence matrice + porte cache + pas de model forcé
wf="$root/../.github/workflows"
vp="$wf/fr-verify-parallel.yml"
[ -f "$vp" ] || fail "fr-verify-parallel.yml absent"
grep -q 'max-parallel:' "$vp" || fail "max-parallel manquant"
grep -q 'reject_cache_hit: true' "$vp" || fail "reject_cache_hit manquant"
grep -q 'no_cache: true' "$vp" || fail "no_cache manquant"
grep -q 'pr-review-comment.sh' "$vp" || fail "comment helper manquant"
# Aucun passage de model: aux runs verify matrice
if grep -E '^\s+model:' "$vp" | grep -v 'description' | grep -q .; then
  fail "model ne doit pas être passé aux runs verify-parallel"
fi
grep -q 'workflow_call:' "$wf/fr-sign-verify.yml" || fail "fr-sign-verify sans workflow_call"
grep -Fq 'group: agent-${{ inputs.target_repo }}-${{ inputs.branch }}' "$wf/fr-sign-verify.yml" \
  || fail "fr-sign-verify concurrency doit sérialiser par dépôt+branche"
if grep -Eq 'group:.*sign-.*inputs\.feature' "$wf/fr-sign-verify.yml"; then
  fail "fr-sign-verify concurrency ne doit pas séparer les features"
fi
grep -q 'feature:' "$wf/fr-fullrun.yml" || fail "fr-fullrun sans entrée feature"
grep -q 'verify_parallel:' "$wf/fr-fullrun.yml" || fail "fr-fullrun sans verify_parallel"
grep -q 'feature="$IN_FEATURE"' "$wf/fr-fullrun.yml" || fail "loop sans feature"
grep -q 'feature: ${{ inputs.feature }}' "$wf/fr-build-engineer.yml" \
  || fail "fr-build-engineer sans feature → _agent-run"
grep -q 'jobs.collect.outputs.status' "$vp" \
  || fail "fr-verify-parallel sans output status (gate fullrun)"
grep -q 'status=ok' "$vp" || fail "collect sans status=ok"

# simulate : dispatch feature=F1 ne touche pas F2 (blocked-features)
[ "$blocked" = "F1" ] || fail "retry ne doit lister que F1"

echo "PASS verify-parallel-plan-test"
