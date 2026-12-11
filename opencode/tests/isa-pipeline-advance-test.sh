#!/usr/bin/env bash
# Tests chaînage isa-pipeline-advance.sh (sans réseau).
#   opencode/tests/isa-pipeline-advance-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

ADV="$root/isa-pipeline-advance.sh"
chmod +x "$ADV"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- should-advance ---
out=$(bash "$ADV" should-advance --status ok --next-step serena) || ko "ok+serena doit avancer"
echo "$out" | grep -q '^yes' || ko "attendu yes : $out"
ok "should-advance ok+serena → yes"

if bash "$ADV" should-advance --status ok --next-step pause-human >/dev/null; then
  ko "pause-human ne doit pas avancer"
fi
ok "should-advance pause-human → no"

if bash "$ADV" should-advance --status timeout --next-step vera >/dev/null; then
  ko "timeout ne doit pas avancer"
fi
ok "should-advance timeout → no"

if bash "$ADV" should-advance --status quota --next-step vera >/dev/null; then
  ko "quota ne doit pas avancer"
fi
ok "should-advance quota → no"

if bash "$ADV" should-advance --status ok --next-step "done" >/dev/null; then
  ko "done ne doit pas avancer"
fi
ok "should-advance done → no"

if bash "$ADV" should-advance --status oom --next-step vera >/dev/null; then
  ko "oom ne doit pas avancer"
fi
ok "should-advance oom → no"

if bash "$ADV" should-advance --status ok --next-step stop-timeout >/dev/null; then
  ko "stop-timeout ne doit pas avancer"
fi
if bash "$ADV" should-advance --status ok --next-step stop-oom >/dev/null; then
  ko "stop-oom ne doit pas avancer"
fi
ok "should-advance stop-timeout/stop-oom → no"

# --- successor carte nominale P3 ---
[ "$(bash "$ADV" successor --step vera)" = serena ] || ko "vera→serena"
[ "$(bash "$ADV" successor --step serena)" = build-parallel ] || ko "serena→build"
[ "$(bash "$ADV" successor --step build-parallel)" = verify-parallel ] || ko "build→verify"
[ "$(bash "$ADV" successor --step verify-parallel)" = max-parallel ] || ko "verify→max"
[ "$(bash "$ADV" successor --step max-parallel)" = max-global ] || ko "max→max-global"
[ "$(bash "$ADV" successor --step max-global)" = close-prep ] || ko "max-global→close-prep"
[ "$(bash "$ADV" successor --step close-prep)" = done ] || ko "close-prep→done"
ok "successor carte vera→…→done"

# --- retry-cap max 2 / feature ---
state="$tmp/state.json"
printf '{"features":{}}\n' > "$state"
bash "$ADV" retry-cap --state "$state" --feature F1 --max 2 >/dev/null || ko "0 retries → continue"
bash "$ADV" retry-cap --state "$state" --feature F1 --max 2 --record >/dev/null || ko "record 1 → continue"
# 2e essai : cur=2 ≥ max → pause
if bash "$ADV" retry-cap --state "$state" --feature F1 --max 2 --record >/dev/null; then
  ko "retries=2 doit pause"
fi
ok "retry-cap max 2 → pause"

# --- dispatch dry + mock gh (un seul appel) ---
cat > "$tmp/gh" <<'EOS'
#!/usr/bin/env bash
echo "MOCK_GH $*" >> "${GH_LOG:?}"
# Refuse -f model
for a in "$@"; do
  case "$a" in
    model=*|-f) ;;
  esac
  if [[ "$a" == model=* ]] || [[ "$a" == -f && "${2-}" == model=* ]]; then
    echo "FORBIDDEN model" >&2
    exit 99
  fi
done
i=0
while [ $i -lt $# ]; do
  i=$((i+1))
  eval "arg=\${$i}"
  if [ "$arg" = "-f" ]; then
    i=$((i+1))
    eval "val=\${$i}"
    case "$val" in
      model=*) echo "FORBIDDEN model arg" >&2; exit 99 ;;
    esac
  fi
done
echo "dispatched"
exit 0
EOS
chmod +x "$tmp/gh"
: > "$tmp/gh.log"
export GH_BIN="$tmp/gh" GH_LOG="$tmp/gh.log"
export ISA_PIPELINE_DISPATCH_SLEEP=0

out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci \
  --ref cursor/test \
  --target-repo antenly \
  --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md \
  --job-name isa-pipe-t \
  --max-parallel 2 \
  --timeout-minutes 28 \
  --next-step serena \
  --step-status ok \
  --prompt-path prompts:prompts/brick-fullrun.md)
echo "$out" | grep -q dispatched || ko "dispatch mock : $out"
n=$(wc -l < "$tmp/gh.log" | tr -d ' ')
[ "$n" = 1 ] || ko "un seul re-dispatch attendu (vu $n)"
grep -q 'workflow run isa-pipeline.yml' "$tmp/gh.log" || ko "workflow isa-pipeline.yml attendu"
grep -q 'target_repo=antenly' "$tmp/gh.log" || ko "target_repo manquant"
grep -q 'next_step=serena' "$tmp/gh.log" || ko "next_step manquant"
grep -q 'step_status=ok' "$tmp/gh.log" || ko "step_status manquant"
! grep -E 'model=' "$tmp/gh.log" || ko "model interdit dans dispatch"
ok "dispatch : un seul re-dispatch sans model (+ next_step)"

# dry-run n'appelle pas gh
: > "$tmp/gh.log"
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r \
  --target-repo antenly --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j \
  --dry-run)
echo "$out" | grep -q '^DRY' || ko "dry-run attendu : $out"
n=$(wc -l < "$tmp/gh.log" | tr -d ' ')
[ "$n" = 0 ] || ko "dry-run ne doit pas appeler gh"
ok "dispatch --dry-run"

# branche interdite
if bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r \
  --target-repo antenly --branch main \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j \
  --dry-run >/dev/null 2>&1; then
  ko "main doit être refusé"
fi
ok "dispatch refuse main"

echo "PASS isa-pipeline-advance-test"
