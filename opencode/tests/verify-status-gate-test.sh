#!/usr/bin/env bash
# Tests de opencode/verify-status-gate.sh : quota/timeout/vide/erreur = rouge,
# et un run n'est vert que si opencode est `ok` ET task_done.md déclare PASS.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
G="$HERE/../verify-status-gate.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# --- 1. statut ok -> PASS ---
out=$(bash "$G" --status ok); rc=$?
eq "$rc" "0" "1a ok -> code 0"
eq "$out" "PASS" "1b ok -> PASS"

# --- 2. quota/timeout/vide/erreur/verdict_fail -> BLOCK ---
for st in quota timeout vide erreur verdict_fail; do
  out=$(bash "$G" --status "$st" 2>&1); rc=$?
  eq "$rc" "1" "2 $st -> code 1"
  printf '%s' "$out" | grep -q '^BLOCK ' && ok "2 $st -> BLOCK" || ko "2 $st -> [$out]"
done

# --- 3. statut absent ou inconnu -> BLOCK ---
bash "$G" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "3a statut absent -> code 1"
bash "$G" --status autre >/dev/null 2>&1; rc=$?
eq "$rc" "1" "3b statut inconnu -> code 1"

# --- 4. require-verdict : task_done absent ou non conforme -> BLOCK ---
bash "$G" --status ok --require-verdict >/dev/null 2>&1; rc=$?
eq "$rc" "1" "4a task_done absent -> code 1"
bash "$G" --status ok --require-verdict --task-done "$T/absent.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "4b task_done introuvable -> code 1"
printf '{"status":"pass"}\n' > "$T/pass.md"
out=$(bash "$G" --status ok --require-verdict --task-done "$T/pass.md"); rc=$?
eq "$rc" "0" "4c pass -> code 0"
eq "$out" "PASS" "4d pass -> PASS"
printf '{"status":"block"}\n' > "$T/block.md"
out=$(bash "$G" --status ok --require-verdict --task-done "$T/block.md" 2>&1); rc=$?
eq "$rc" "1" "4e block -> code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "4f block -> BLOCK" || ko "4f block -> [$out]"
printf '{"status":"fail"}\n' > "$T/fail.md"
bash "$G" --status ok --require-verdict --task-done "$T/fail.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "4g fail -> code 1"
printf 'PASS\n' > "$T/bad.md"
bash "$G" --status ok --require-verdict --task-done "$T/bad.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "4h première ligne non conforme -> code 1"

# --- 5. quota reste rouge même avec un task_done PASS ---
bash "$G" --status quota --require-verdict --task-done "$T/pass.md" >/dev/null 2>&1; rc=$?
eq "$rc" "1" "5 quota + pass -> code 1 (quota prime)"

# --- 6. cas quota simulé (oc-result du harnais) -> échec de la porte ---
sim="$T/sim"; mkdir -p "$sim"
printf 'status=quota\nmodel=opencode/deepseek-v4.1-flash-free\nrc=0\n' > "$sim/oc-result"
cp "$T/pass.md" "$sim/task-done"
st=$(sed -n 's/^status=//p' "$sim/oc-result" | tail -1)
out=$(bash "$G" --status "$st" --task-done "$sim/task-done" --require-verdict 2>&1); rc=$?
eq "$rc" "1" "6a quota simulé -> échec"
printf '%s\n' "$out" | grep -q '^BLOCK quota' && ok "6b quota simulé -> BLOCK quota" || ko "6b quota simulé -> [$out]"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
