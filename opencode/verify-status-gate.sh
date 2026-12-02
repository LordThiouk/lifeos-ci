#!/usr/bin/env bash
# Porte de statut des verify : quota, timeout, vide, erreur = rouge.
# Un run ne peut être vert que si le statut opencode est `ok` ET que
# task_done.md commence par un verdict PASS/BLOCK explicite (PASS pour vert).
#
#   opencode/verify-status-gate.sh --status <ok|quota|timeout|vide|erreur|verdict_fail>
#                                  [--task-done <fichier>] [--require-verdict]
#
# Sortie : `PASS` (code 0) ou `BLOCK <raison>` (code 1).
set -euo pipefail

status=""
task_done=""
require_verdict=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --status) status=${2-}; shift 2 ;;
    --task-done) task_done=${2-}; shift 2 ;;
    --require-verdict) require_verdict=1; shift ;;
    -h|--help)
      sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "verify-status-gate: option inconnue : $1" >&2; exit 2 ;;
  esac
done

case "${status:-}" in
  ok) ;;
  quota) echo "BLOCK quota atteint (rouge, jamais vert)"; exit 1 ;;
  timeout) echo "BLOCK timeout"; exit 1 ;;
  vide) echo "BLOCK sortie vide"; exit 1 ;;
  erreur) echo "BLOCK erreur opencode"; exit 1 ;;
  verdict_fail) echo "BLOCK verdict non PASS"; exit 1 ;;
  "") echo "BLOCK statut absent"; exit 1 ;;
  *) echo "BLOCK statut inconnu : $status"; exit 1 ;;
esac

if [ "$require_verdict" -eq 1 ]; then
  if [ -z "$task_done" ] || [ ! -f "$task_done" ]; then
    echo "BLOCK task_done.md absent (aucun verdict PASS/BLOCK)"
    exit 1
  fi
  first=$(head -n1 "$task_done" | tr -d '\r')
  case "$first" in
    '{"status":"pass"}') echo "PASS"; exit 0 ;;
    '{"status":"block"}'|'{"status":"fail"}') echo "BLOCK verdict déclaré ${first}"; exit 1 ;;
    *) echo "BLOCK 1re ligne non conforme : ${first:0:80}"; exit 1 ;;
  esac
fi

echo "PASS"
