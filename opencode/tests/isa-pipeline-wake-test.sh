#!/usr/bin/env bash
# Tests wake_pipeline opt-in (isa-pipeline-wake.sh + YAML).
#   opencode/tests/isa-pipeline-wake-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
wf="$here/../../.github/workflows/isa-human-tick.yml"
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

WAKE="$root/isa-pipeline-wake.sh"
chmod +x "$WAKE"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- YAML : défaut false ---
python3 - "$wf" <<'PY' || exit 1
import sys, yaml
y = yaml.safe_load(open(sys.argv[1]))
on = y.get("on", y.get(True))
for block in ("workflow_dispatch", "workflow_call"):
    w = on[block]["inputs"]["wake_pipeline"]
    assert w.get("default") is False, "%s wake_pipeline default=%r" % (block, w.get("default"))
    assert w.get("type") == "boolean"
print("OK   yaml wake_pipeline default false")
PY
ok "yaml wake_pipeline défaut false"

# --- should-wake ---
if bash "$WAKE" should-wake --status ok --wake-pipeline false >/dev/null; then
  ko "wake=false ne doit pas réveiller"
fi
ok "should-wake ok+false → no"

out=$(bash "$WAKE" should-wake --status ok --wake-pipeline true) || ko "ok+true doit wake"
echo "$out" | grep -q '^yes' || ko "attendu yes : $out"
ok "should-wake ok+true → yes"

for st in timeout quota refuse error; do
  if bash "$WAKE" should-wake --status "$st" --wake-pipeline true >/dev/null; then
    ko "$st ne doit pas wake même si wake=true"
  fi
done
ok "should-wake 124/quota/refuse → no"

# --- dispatch mock sans model ---
cat > "$tmp/gh" <<'EOS'
#!/usr/bin/env bash
echo "MOCK_GH $*" >> "${GH_LOG:?}"
i=0
while [ $i -lt $# ]; do
  i=$((i+1))
  eval "arg=\${$i}"
  if [ "$arg" = "-f" ]; then
    i=$((i+1))
    eval "val=\${$i}"
    case "$val" in
      model=*) echo "FORBIDDEN model" >&2; exit 99 ;;
    esac
  fi
done
echo "woke"
exit 0
EOS
chmod +x "$tmp/gh"
: > "$tmp/gh.log"
export GH_BIN="$tmp/gh" GH_LOG="$tmp/gh.log"

# ISA MEMORY sans prompt_path → refus (anti brick-fullrun)
if bash "$WAKE" dispatch \
  --repo LordThiouk/lifeos-ci --ref main-tools \
  --target-repo antenly --branch feat/ht \
  --isa-path MEMORY/WORK/demo/ISA.md \
  --job-name isa-pipeline --pr-number 97 >/dev/null 2>"$tmp/wake-err.txt"; then
  ko "MEMORY/… sans prompt_path doit échouer"
fi
grep -qi 'prompt_path' "$tmp/wake-err.txt" || ko "message prompt_path attendu : $(cat "$tmp/wake-err.txt")"
ok "wake refuse MEMORY/… sans prompt_path"

: > "$tmp/gh.log"
out=$(bash "$WAKE" dispatch \
  --repo LordThiouk/lifeos-ci --ref main-tools \
  --target-repo antenly --branch feat/ht \
  --isa-path MEMORY/WORK/demo/ISA.md \
  --job-name isa-pipeline --pr-number 97 \
  --prompt-path target:MEMORY/WORK/demo/PROMPT.md \
  --next-step max-global)
echo "$out" | grep -q woke || ko "dispatch wake : $out"
grep -q 'isa-pipeline.yml' "$tmp/gh.log" || ko "isa-pipeline.yml attendu"
grep -q 'prompt_path=target:MEMORY/WORK/demo/PROMPT.md' "$tmp/gh.log" || ko "prompt_path manquant"
grep -q 'next_step=max-global' "$tmp/gh.log" || ko "next_step manquant"
! grep -E 'model=' "$tmp/gh.log" || ko "model interdit"
ok "wake dispatch avec prompt_path + next_step, sans model"

# Step wake présent dans le YAML
grep -q 'Wake isa-pipeline' "$wf" || ko "step wake absent"
grep -q 'isa-pipeline-wake.sh' "$wf" || ko "appel wake.sh absent"
grep -q 'pipeline_prompt_path' "$wf" || ko "input pipeline_prompt_path absent"
ok "yaml step wake branché"

echo "PASS isa-pipeline-wake-test"
