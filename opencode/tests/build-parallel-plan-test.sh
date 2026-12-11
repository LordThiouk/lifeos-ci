#!/usr/bin/env bash
# Tests lot B : overlap, vagues, merge-back conflit, max-parallel, pas de sign/pr
# mid-flight, pas d'auto-delete build/*. Aucun réseau.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
plan="$root/build-parallel-plan.sh"
overlap="$root/feature-overlap.sh"
merge="$root/build-merge-back.sh"
sign="$root/build-sign-post-merge.sh"
stale="$root/list-stale-build-branches.sh"
fail() { echo "FAIL: $*" >&2; exit 1; }
chmod +x "$plan" "$overlap" "$merge" "$sign" "$stale" 2>/dev/null || true

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ISA 3 features : F1 et F2 partagent un fichier ; F3 disjoint
cat > "$tmp/ISA.md" <<'EOF'
## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-A1 | bash | t | t | bash test/a1.sh | literal |
| ISC-A2 | bash | t | t | bash test/shared.sh | literal |
| ISC-B1 | bash | t | t | bash test/shared.sh | literal |
| ISC-B2 | bash | t | t | bash test/b2.sh | literal |
| ISC-C1 | bash | t | t | bash lib/c1.sh | literal |
| ISC-C2 | bash | t | t | bash lib/c2.sh | literal |

## Features

### F1 · Alpha

- [ ] ISC-A1: a1 [app: x · preuve: test/a1.sh]
- [ ] ISC-A2: a2 [app: x · preuve: test/shared.sh]

### F2 · Beta

- [ ] ISC-B1: b1 [app: x · preuve: test/shared.sh]
- [ ] ISC-B2: b2 [app: x · preuve: test/b2.sh]

### F3 · Gamma

- [ ] ISC-C1: c1 [app: x · preuve: lib/c1.sh]
- [ ] ISC-C2: c2 [app: x · preuve: lib/c2.sh]
EOF

# --- overlap ---
pairs=$("$overlap" pairs --isa "$tmp/ISA.md" --features "F1,F2,F3")
printf '%s\n' "$pairs" | grep -q $'F1\tF2' || fail "F1-F2 doivent overlap"
printf '%s\n' "$pairs" | grep -q F3 && fail "F3 ne doit pas apparaître en pair overlap" || true
# F3 seul ne overlap avec personne
printf '%s\n' "$pairs" | grep -E 'F3' && fail "F3 dans pairs" || ok_overlap=1

waves=$("$overlap" waves --isa "$tmp/ISA.md" --features "F1,F2,F3" --json)
# F1 et F2 pas dans la même vague ; F3 peut rejoindre F1 ou F2
w1=$("$overlap" waves --isa "$tmp/ISA.md" --features "F1,F2,F3" --json | jq -r '.wave_of.F1')
w2=$(printf '%s' "$waves" | jq -r '.wave_of.F2')
w3=$(printf '%s' "$waves" | jq -r '.wave_of.F3')
[ "$w1" != "$w2" ] || fail "F1 et F2 même vague ($w1)"
nw=$(printf '%s' "$waves" | jq '.waves | length')
[ "$nw" -ge 2 ] || fail "attendu ≥2 vagues, got $nw"

# --- matrix / même schéma de branche / 4 agents ---
mj=$("$plan" matrix --isa "$tmp/ISA.md" --run-id "run42" --features "F1,F2,F3" --json)
agents=$(printf '%s' "$mj" | jq -r '[.matrix[].agent] | unique | sort | join(",")')
[ "$agents" = "aditi-ui,anvil,engineer,forge-code" ] || fail "agents=$agents"
# 3 features × 4 agents = 12
count=$(printf '%s' "$mj" | jq '.matrix | length')
[ "$count" = 12 ] || fail "attendu 12 cellules, got $count"
# Toutes les branches partagent le même run_id et préfixe build/
bads=$(printf '%s' "$mj" | jq -r '.matrix[].build_branch' | grep -cvE '^build/ISA/F[0-9]+-run42$' || true)
# slug may be ISA from basename
printf '%s' "$mj" | jq -r '.matrix[].build_branch' | while read -r b; do
  printf '%s' "$b" | grep -Eq '^build/[A-Za-z0-9._-]+/F[0-9]+(_F[0-9]+)*-run42$' \
    || fail "branche invalide: $b"
  case "$b" in main|master|*main*|*master*) fail "trunk dans $b" ;; esac
done
parent_req=$(printf '%s' "$mj" | jq -r '.parent_sha_required')
[ "$parent_req" = true ] || fail "parent_sha_required"
tmax=$(printf '%s' "$mj" | jq -r '.timeout_minutes_default')
[ "$tmax" = 28 ] || fail "timeout default=$tmax"
mp=$(printf '%s' "$mj" | jq -r '.max_parallel_default')
[ "$mp" = 3 ] || fail "max_parallel default=$mp"

# wave-matrix features-only : F1 et F2 vagues distinctes
wm0=$("$plan" wave-matrix --isa "$tmp/ISA.md" --run-id run42 --features "F1,F2,F3" --wave 0 --features-only)
wm1=$("$plan" wave-matrix --isa "$tmp/ISA.md" --run-id run42 --features "F1,F2,F3" --wave 1 --features-only)
# Union des features des deux premières vagues = 3 (ou plus si F3 dans wave0)
n0=$(printf '%s' "$wm0" | jq '.matrix | length')
n1=$(printf '%s' "$wm1" | jq '.matrix | length')
[ "$((n0 + n1))" -ge 2 ] || fail "vagues features-only trop petites"

# --- merge-back conflit ---
repo="$tmp/repo"
mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.email t@t.t
git -C "$repo" config user.name t
echo base > "$repo/file.txt"
cp "$tmp/ISA.md" "$repo/ISA.md"
git -C "$repo" add .
git -C "$repo" commit -q -m init
git -C "$repo" branch -M feature/pr
parent=$(git -C "$repo" rev-parse HEAD)

# Créer build branches au même SHA
b1=$("$plan" branch-name --isa "$repo/ISA.md" --feature F1 --run-id run42)
b2=$("$plan" branch-name --isa "$repo/ISA.md" --feature F2 --run-id run42)
git -C "$repo" branch "$b1" "$parent"
git -C "$repo" branch "$b2" "$parent"

# Divergence conflictuelle sur le même fichier
git -C "$repo" checkout -q "$b1"
echo from-f1 > "$repo/file.txt"
git -C "$repo" add file.txt && git -C "$repo" commit -q -m f1
git -C "$repo" checkout -q "$b2"
echo from-f2 > "$repo/file.txt"
git -C "$repo" add file.txt && git -C "$repo" commit -q -m f2
git -C "$repo" checkout -q feature/pr

set +e
"$merge" merge --repo-dir "$repo" --pr-branch feature/pr --order "F1,F2" \
  --run-id run42 --isa "$repo/ISA.md" --no-push >/tmp/merge-out.txt 2>/tmp/merge-err.txt
rc=$?
set -e
[ "$rc" -eq 10 ] || fail "attendu exit 10 conflit, got $rc"
grep -q CONFLICT /tmp/merge-err.txt || fail "message CONFLICT absent"

body=$("$merge" conflict-body --feature F2 --build-branch "$b2" \
  --pr-branch feature/pr --sha "$parent")
printf '%s\n' "$body" | grep -q 'conflit merge-back' || fail "corps conflit"
printf '%s\n' "$body" | grep -q 'pas de force-push' || fail "mention force-push"

# dry-run post-conflict
"$merge" post-conflict --repo LordThiouk/antenly --pr 97 --feature F2 \
  --build-branch "$b2" --pr-branch feature/pr --sha "$parent" --dry-run \
  | grep -q 'Build parallèle' || fail "post-conflict dry-run"

# merge sans conflit (ordre F3 seul après reset)
git -C "$repo" checkout -q feature/pr
git -C "$repo" reset --hard "$parent"
b3=$("$plan" branch-name --isa "$repo/ISA.md" --feature F3 --run-id run42)
git -C "$repo" branch -f "$b3" "$parent"
git -C "$repo" checkout -q "$b3"
echo only-f3 > "$repo/only-f3.txt"
git -C "$repo" add only-f3.txt && git -C "$repo" commit -q -m f3
git -C "$repo" checkout -q feature/pr
"$merge" merge --repo-dir "$repo" --pr-branch feature/pr --order "F3" \
  --run-id run42 --isa "$repo/ISA.md" --no-push | grep -q FINAL_SHA= \
  || fail "merge F3 sans FINAL_SHA"

# --- sign-post : refus sur build/* ; dry-run OK sur PR ; isc-plan ---
git -C "$repo" checkout -q "$b3"
set +e
"$sign" sign --repo-dir "$repo" --isa-rel ISA.md --dry-run >/tmp/sign-bad.txt 2>/tmp/sign-bad.err
src=$?
set -e
[ "$src" -ne 0 ] || fail "sign dry-run aurait dû refuser build/*"
grep -qi 'build' /tmp/sign-bad.err || fail "erreur build/* attendue"

git -C "$repo" checkout -q feature/pr
"$sign" sign --repo-dir "$repo" --isa-rel ISA.md --dry-run | grep -q 'DRY sign' \
  || fail "dry-run sign PR"
isc=$("$sign" isc-plan --isa "$tmp/ISA.md" --features "F1,F2,F3" --json)
printf '%s' "$isc" | jq -e '.target == "isc-per-isc"' >/dev/null || fail "cible isc-per-isc"
printf '%s' "$isc" | jq -e '.build_sign_step == 4' >/dev/null || fail "step 4"
printf '%s' "$isc" | jq -e '.features | length == 3' >/dev/null || fail "3 features isc"

# --- stale listing : pas de delete ; filtre >7j + merged ---
now=1700000000
# epoch old = now - 8 days
old=$((now - 8 * 86400))
fresh=$((now - 2 * 86400))
cat > "$tmp/refs.txt" <<EOF
${old}	build/ISA/F1-old	abc123	1
${old}	build/ISA/F2-old	def456	0
${fresh}	build/ISA/F3-new	ghi789	1
${old}	feature/not-build	zzz	1
EOF
out=$("$stale" parse-local --input "$tmp/refs.txt" --days 7 --now "$now" --json)
# Seule F1-old (old + merged=1)
n=$(printf '%s' "$out" | jq 'length')
[ "$n" = 1 ] || fail "stale count=$n (attendu 1)"
printf '%s' "$out" | jq -e '.[0].branch == "build/ISA/F1-old"' >/dev/null || fail "mauvaise branche stale"
printf '%s' "$out" | jq -e '.[0].auto_delete == false' >/dev/null || fail "auto_delete doit être false"
set +e
"$stale" delete 2>/tmp/del.err
drc=$?
set -e
[ "$drc" -ne 0 ] || fail "delete aurait dû échouer"
grep -qi 'interdit\|OK Papa\|suppression' /tmp/del.err || fail "message anti-delete"

# --- workflows : contrats ---
wf="$root/../.github/workflows"
bp="$wf/fr-build-parallel.yml"
[ -f "$bp" ] || fail "fr-build-parallel.yml absent"
grep -q 'max-parallel:' "$bp" || fail "max-parallel manquant"
grep -q 'timeout_minutes' "$bp" || fail "timeout_minutes"
grep -q "default: \"28\"" "$bp" || fail "timeout défaut 28"
grep -q 'skip_sign_carry: true' "$wf/fr-build-feature.yml" || fail "skip_sign dans feature"
grep -q 'skip_pr: true' "$wf/fr-build-feature.yml" || fail "skip_pr dans feature"
grep -q 'brick-build-retry' "$bp" || fail "prompt retry manquant"
grep -q 'workflow_dispatch:' "$bp" || fail "dispatch (exposable main)"
grep -q 'workflow_call:' "$bp" || fail "workflow_call"
# Pas de model forcé
if grep -E '^\s+model:' "$bp" | grep -v 'description' | grep -q .; then
  fail "model ne doit pas être passé à build-parallel"
fi
"$plan" assert-no-mid-sign --workflow "$bp" | grep -q ok || fail "assert-no-mid-sign"
grep -q 'list-stale-build-branches' "$wf/list-stale-build-branches.yml" \
  || fail "workflow listing absent"
grep -q 'auto_delete=false\|aucune suppression\|sans delete' "$wf/list-stale-build-branches.yml" \
  || fail "listing doit rappeler pas de delete"
grep -q 'feature: \${{ inputs.feature }}' "$wf/fr-build-engineer.yml" \
  || fail "fr-build-engineer sans feature"
grep -q 'skip_sign_carry:' "$wf/_agent-run.yml" || fail "_agent-run sans skip_sign_carry"
grep -q 'SKIP_SIGN_CARRY' "$wf/_agent-run.yml" || fail "SKIP_SIGN_CARRY unused"
grep -q 'build_parallel:' "$wf/fr-fullrun.yml" || fail "fr-fullrun sans build_parallel"
grep -q 'only != '\''build-parallel'\''' "$wf/fr-fullrun.yml" \
  || fail "chemin séquentiel non protégé"
grep -q 'feature:' "$wf/fr-fullrun.yml" || fail "fr-fullrun sans feature"
[ -f "$root/../prompts/brick-build-retry.md" ] || fail "prompt retry absent"

# Même SHA parent : toutes les build branches d'un run dérivent du naming run_id
run_ids=$(printf '%s' "$mj" | jq -r '.matrix[].build_branch' | sed 's/.*-//' | sort -u)
[ "$run_ids" = "run42" ] || fail "run_id multiple: $run_ids"

echo "PASS build-parallel-plan-test"
