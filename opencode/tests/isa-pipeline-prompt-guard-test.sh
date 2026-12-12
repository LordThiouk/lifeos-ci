#!/usr/bin/env bash
# Garde prompt_path : brick-fullrun.md interdit avec isa_path MEMORY/… (E2E Fix 3).
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
wf="$here/../../.github/workflows/isa-pipeline.yml"
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

grep -q 'interdit avec isa_path produit' "$wf" \
  || ko "garde brick-fullrun absente de isa-pipeline.yml"
grep -q 'prompts:prompts/brick-fullrun.md' "$wf" \
  || ko "défaut brick-fullrun encore référencé (garde doit le citer)"
ok "yaml : garde brick-fullrun + MEMORY/"

WAKE="$here/../isa-pipeline-wake.sh"
chmod +x "$WAKE"
if bash "$WAKE" dispatch \
  --repo LordThiouk/lifeos-ci --ref main --dry-run \
  --target-repo antenly --branch feat/x \
  --isa-path MEMORY/WORK/x/ISA.md --job-name j >/dev/null 2>"$tmp/err.txt"; then
  ko "wake dry MEMORY sans prompt doit échouer"
fi
grep -qi 'prompt_path' "$tmp/err.txt" || ko "err prompt attendu : $(cat "$tmp/err.txt")"
ok "wake dry : refuse MEMORY sans prompt"

out=$(bash "$WAKE" dispatch \
  --repo LordThiouk/lifeos-ci --ref main --dry-run \
  --target-repo antenly --branch feat/x \
  --isa-path MEMORY/WORK/x/ISA.md --job-name j \
  --prompt-path target:MEMORY/WORK/x/PROMPT.md)
echo "$out" | grep -q '^DRY' || ko "DRY attendu : $out"
echo "$out" | grep -q 'prompt_path=target:MEMORY/WORK/x/PROMPT.md' || ko "prompt dans DRY"
ok "wake dry : prompt ISA accepté"

echo "PASS isa-pipeline-prompt-guard-test"
