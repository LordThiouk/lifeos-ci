#!/usr/bin/env bash
# Preuves dédiées lot B (b)(c)(d) — sans opencode, sans push distant.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OVERLAP="$ROOT/opencode/feature-overlap.sh"
PLAN="$ROOT/opencode/build-parallel-plan.sh"
MERGE="$ROOT/opencode/build-merge-back.sh"
SIGN="$ROOT/opencode/build-sign-post-merge.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/ISA.md" <<'EOF'
## Test Strategy
| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-A1 | bash | t | t | bash shared/demo.sh | literal |
| ISC-A2 | bash | t | t | bash a2.sh | literal |
| ISC-B1 | bash | t | t | bash shared/demo.sh | literal |
| ISC-B2 | bash | t | t | bash b2.sh | literal |
| ISC-C1 | bash | t | t | bash c1.sh | literal |
| ISC-C2 | bash | t | t | bash c2.sh | literal |
## Features
### F1 · Alpha
- [ ] ISC-A1: a [app: x · preuve: shared/demo.sh]
- [ ] ISC-A2: a2 [app: x · preuve: a2.sh]
### F2 · Beta
- [ ] ISC-B1: b [app: x · preuve: shared/demo.sh]
- [ ] ISC-B2: b2 [app: x · preuve: b2.sh]
### F3 · Gamma
- [ ] ISC-C1: c [app: x · preuve: c1.sh]
- [ ] ISC-C2: c2 [app: x · preuve: c2.sh]
EOF

# (b) sérialisation quand 2 features touchent le même fichier
waves=$("$OVERLAP" waves --isa "$tmp/ISA.md" --features F1,F2,F3 --json)
echo "$waves" | jq -e '.waves[0].features == ["F1","F3"]' >/dev/null
echo "$waves" | jq -e '.waves[1].features == ["F2"]' >/dev/null
echo "PASS (b) overlap waves"

# (d) conflit → exit 10, script sans force
repo_d="$tmp/d"
mkdir -p "$repo_d" && cd "$repo_d"
git init -q
git config user.email t@t.t
git config user.name t
echo base > file.txt
cp "$tmp/ISA.md" ISA.md
git add . && git commit -q -m init
git branch -M feature/pr
PARENT=$(git rev-parse HEAD)
b1=$("$PLAN" branch-name --isa ISA.md --feature F1 --run-id harnessd)
b2=$("$PLAN" branch-name --isa ISA.md --feature F2 --run-id harnessd)
git branch "$b1" "$PARENT"
git branch "$b2" "$PARENT"
git checkout -q "$b1" && echo f1 > file.txt && git add file.txt && git commit -q -m f1
git checkout -q "$b2" && echo f2 > file.txt && git add file.txt && git commit -q -m f2
git checkout -q feature/pr
set +e
err=$("$MERGE" merge --repo-dir . --pr-branch feature/pr --order F1,F2 \
  --run-id harnessd --isa ISA.md --no-push 2>&1)
rc=$?
set -e
[ "$rc" -eq 10 ]
echo "$err" | grep -q 'CONFLICT feature=F2'
# Interdit : options force actives (ignore commentaires « jamais --force »)
! grep -E '^[^#]*((git +push|push) +.*--force|--force-with-lease| push -f )' "$MERGE"
echo "PASS (d) conflict exit 10"

# (c) merge-back propre + isc-plan sur SHA final
repo_c="$tmp/c"
mkdir -p "$repo_c" && cd "$repo_c"
git init -q
git config user.email t@t.t
git config user.name t
echo base > a.txt
echo base > b.txt
cp "$tmp/ISA.md" ISA.md
git add . && git commit -q -m init
git branch -M feature/pr
PARENT=$(git rev-parse HEAD)
b1=$("$PLAN" branch-name --isa ISA.md --feature F1 --run-id harnessc)
b3=$("$PLAN" branch-name --isa ISA.md --feature F3 --run-id harnessc)
git branch "$b1" "$PARENT"
git branch "$b3" "$PARENT"
git checkout -q "$b1" && echo f1 > a.txt && git add a.txt && git commit -q -m f1
git checkout -q "$b3" && echo f3 > b.txt && git add b.txt && git commit -q -m f3
git checkout -q feature/pr
out=$("$MERGE" merge --repo-dir . --pr-branch feature/pr --order F1,F3 \
  --run-id harnessc --isa ISA.md --no-push)
final=$(printf '%s\n' "$out" | awk -F= '/^FINAL_SHA=/{print $2}')
[ -n "$final" ] || final=$(git rev-parse HEAD)
"$SIGN" assert-final-sha --repo-dir . --expected "$final" >/dev/null
plan=$("$SIGN" isc-plan --isa ISA.md --json)
echo "$plan" | jq -e '.' >/dev/null
echo "PASS (c) merge-back + isc-plan FINAL_SHA=$final"

echo "PASS build-parallel-e2e-harness-test"
