#!/usr/bin/env bash
# Porte cache (lot A′) : refuse un verdict servi par cache quand reject_cache_hit
# est actif (vera / verify / max).
#
#   opencode/reject-cache-hit.sh --enabled true|false --model <nom>
#                                [--oc-result <fichier>]
#
# Sortie : `PASS` (code 0) ou `BLOCK <raison>` (code 1).
# Si --oc-result est fourni, le model= du fichier prime sur --model.
set -euo pipefail

enabled=""
model=""
oc_result=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --enabled) enabled=${2-}; shift 2 ;;
    --model) model=${2-}; shift 2 ;;
    --oc-result) oc_result=${2-}; shift 2 ;;
    -h|--help)
      sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "reject-cache-hit: option inconnue : $1" >&2; exit 2 ;;
  esac
done

case "${enabled:-}" in
  true|TRUE|1|yes|YES) ;;
  false|FALSE|0|no|NO|"")
    echo "PASS"
    exit 0
    ;;
  *)
    echo "BLOCK reject_cache_hit invalide : ${enabled}" >&2
    exit 2
    ;;
esac

if [ -n "$oc_result" ]; then
  if [ ! -f "$oc_result" ]; then
    echo "BLOCK oc-result introuvable : $oc_result"
    exit 1
  fi
  model=$(sed -n 's/^model=//p' "$oc_result" | tail -1 | tr -d '[:space:]')
fi

model=$(printf '%s' "${model:-}" | tr -d '[:space:]')
if [ "$model" = "cache" ]; then
  echo "BLOCK model=cache interdit (reject_cache_hit) — rejeu réel requis pour vera/verify/max"
  exit 1
fi

echo "PASS"
exit 0
