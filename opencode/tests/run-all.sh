#!/usr/bin/env bash
# Lance tous les tests de ce dépôt. Code de sortie non nul si un test échoue ou si
# un fichier *-test.sh présent n'est pas explicitement listé ci-dessous.
#   bash opencode/tests/run-all.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Liste explicite : la preuve que chaque test du socle est lancé (aucun oubli).
TESTS=(
  agent-run-concurrency-test.sh
  hf-corpus-test.sh
  agent-run-flutter-test.sh
  agent-autostop-test.sh
  agent-run-livelog-test.sh
  agent-run-preflight-test.sh
  agent-run-build-reanchor-test.sh
  agent-run-wippush-test.sh
  agent-run-silence-test.sh
  silence-watch-test.sh
  task-silence-input-test.sh
  http-timeout-silence-test.sh
  agents-load-test.sh
  allowed-repos-test.sh
  allowed-repos-lifeos-test.sh
  autosave-test.sh
  push-branch-test.sh
  critical-state-isolation-test.sh
  critical-frozen-tools-test.sh
  critical-git-isolation-test.sh
  internals-test.sh
  internal-logs-test.sh
  kill-agent-test.sh
  public-output-test.sh
  role-guards-test.sh
  agent-trace-test.sh
  lifeos-chain-test.sh
  lifeos-guard-test.sh
  memcap-livelog-test.sh
  memcap-test.sh
  notify-test.sh
  quota-test.sh
  redact-test.sh
  isa-features-test.sh
  build-parallel-plan-test.sh
  isa-ui-scope-test.sh
  build-parallel-e2e-harness-test.sh
  build-merge-back-isa-union-test.sh
  human-tick-pr-test.sh
  isa-pipeline-concurrency-test.sh
  isa-pipeline-advance-test.sh
  isa-pipeline-wake-test.sh
  isa-pipeline-prompt-guard-test.sh
  isa-pipeline-timeout-test.sh
  isa-pipeline-bricks-test.sh
  isa-pipeline-close-prep-test.sh
  isa-pipeline-stop-test.sh
  verify-verdict-test.sh
  verify-status-gate-test.sh
  verify-raw-tests-test.sh
  raw-tests-env-test.sh
  ffmpeg-produit-test.sh
  expose-rust-test.sh
  verify-mech-checks-test.sh
  verify-mech-checks-remote-branches-test.sh
  verify-workflow-test.sh
  reject-cache-hit-test.sh
  sign-vera-carry-test.sh
  sign-max-close-test.sh
  ensure-completeness-pre-test.sh
  verify-parallel-plan-test.sh
  max-parallel-plan-test.sh
  human-only-raw-test.sh
  verdict-preserve-waiting-test.sh
  finalize-verdict-test.sh
  isa-pipeline-router-test.sh
  isa-pipeline-dashboard-test.sh
  isa-pipeline-dash-refresh-test.sh
  max-global-preflight-feature-test.sh
  max-global-preflight-gate-test.sh
  split-diff-test.sh
  subagent-fail-test.sh
  watchdog-test.sh
  upstream-fullrun/agent-idle-test.sh
  upstream-fullrun/allowed-repos-cwd-test.sh
  upstream-fullrun/chain-step-test.sh
  upstream-fullrun/checkpoint-watchdog-verdict-test.sh
  upstream-fullrun/done-check-test.sh
  upstream-fullrun/extra-repos-test.sh
  upstream-fullrun/ffmpeg-install-test.sh
  upstream-fullrun/first-link-prompt-test.sh
  upstream-fullrun/hmac-state-test.sh
  upstream-fullrun/hook-profile-install-test.sh
  upstream-fullrun/leaklog-test.sh
  upstream-fullrun/livelog-test.sh
  upstream-fullrun/merge-signed-carry-test.sh
  upstream-fullrun/oc-deadline-test.sh
  upstream-fullrun/preannot-test.sh
  upstream-fullrun/preflight-test.sh
  upstream-fullrun/prompt-contract-test.sh
  upstream-fullrun/stall-resume-test.sh
  upstream-fullrun/start-step-test.sh
  upstream-fullrun/stop-after-step-test.sh
  upstream-fullrun/stop-step-target-agent-test.sh
  upstream-fullrun/turn-end-test.sh
  upstream-fullrun/unit-contract-test.sh
  upstream-fullrun/wippush-test.sh
  upstream-fullrun/with-emulators-test.sh
)

failed=0
ran=0
for name in "${TESTS[@]}"; do
  t="$here/$name"
  if [ ! -f "$t" ]; then
    echo "::error::test listé mais absent : $t"
    failed=1
    continue
  fi
  ran=$((ran + 1))
  echo "==> $name"
  if bash "$t"; then
    echo "<== ok $name"
  else
    echo "::error::test échoué : $t"
    failed=1
  fi
done

# Complétude : tout fichier *-test.sh présent doit figurer dans TESTS.
for t in "$here"/*-test.sh; do
  [ -f "$t" ] || continue
  base=$(basename "$t")
  found=0
  for name in "${TESTS[@]}"; do
    [ "$name" = "$base" ] && { found=1; break; }
  done
  if [ "$found" -eq 0 ]; then
    echo "::error::test non listé dans run-all.sh : $base"
    failed=1
  fi
done

if [ "$ran" -eq 0 ]; then
  echo "::error::aucun test trouvé dans $here"
  exit 1
fi
if [ "$failed" -ne 0 ]; then
  echo "ECHEC : au moins un test a échoué"
  exit 1
fi
echo "PASS : $ran suite(s) de tests"
