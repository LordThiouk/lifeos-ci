#!/usr/bin/env bash
# Garantit que l'étape 1 (completeness_pre) est évaluée et signée dans
# fullrun-carry.json : CheckCompleteness déterministe (aucun modèle), puis
# opencode/sign-completeness-pre.mjs. Réutilise la logique de
# .github/workflows/fr-completeness-pre.yml sans rien réécrire si l'étape 1
# est déjà signée sur l'empreinte courante.
#
# Usage :
#   HOME=<dir avec .claude/LIFEOS/MEMORY/STATE/.isa-stamp-key> \
#     opencode/ensure-completeness-pre.sh \
#       --isa <ISA.md> \
#       --check-ts <…/CheckCompleteness.ts> \
#       --carry-ts <…/FullRunCarry.ts>
#
# Exit 0 si CheckCompleteness passe et que l'étape 1 est signée (ou déjà à jour).
# Exit non nul si CheckCompleteness échoue ou si la signature échoue.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
sign="$here/sign-completeness-pre.mjs"

isa=""
check_ts=""
carry_ts=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --isa|--check-ts|--carry-ts)
      [ "$#" -ge 2 ] || { echo "[ensure-completeness-pre] $1 sans valeur" >&2; exit 64; }
      case "$1" in
        --isa) isa="$2" ;;
        --check-ts) check_ts="$2" ;;
        --carry-ts) carry_ts="$2" ;;
      esac
      shift 2
      ;;
    *)
      echo "[ensure-completeness-pre] argument inattendu : $1" >&2
      exit 64
      ;;
  esac
done

[ -n "$isa" ] || { echo "[ensure-completeness-pre] --isa manquant" >&2; exit 64; }
[ -n "$check_ts" ] || { echo "[ensure-completeness-pre] --check-ts manquant" >&2; exit 64; }
[ -n "$carry_ts" ] || { echo "[ensure-completeness-pre] --carry-ts manquant" >&2; exit 64; }
[ -f "$isa" ] || { echo "::error::ISA introuvable : $isa" >&2; exit 1; }
[ -f "$check_ts" ] || { echo "::error::CheckCompleteness.ts introuvable : $check_ts" >&2; exit 1; }
[ -f "$carry_ts" ] || { echo "::error::FullRunCarry.ts introuvable : $carry_ts" >&2; exit 1; }
[ -f "$sign" ] || { echo "::error::sign-completeness-pre.mjs introuvable : $sign" >&2; exit 1; }
command -v bun >/dev/null 2>&1 || { echo "::error::bun absent : étape 1 non signable" >&2; exit 1; }

set +e
bun "$check_ts" "$isa"
rc=$?
set -e
if [ "$rc" -ne 0 ]; then
  if [ "$rc" -eq 2 ]; then
    echo "::error::CheckCompleteness : fail (exit 2) — étape 1 non signée" >&2
  else
    echo "::error::CheckCompleteness : usage/erreur (exit $rc) — étape 1 non signée" >&2
  fi
  exit 1
fi
echo "CheckCompleteness : pass"

set +e
out=$(LIFEOS_CARRY_TS="$carry_ts" bun "$sign" --isa "$isa")
rc=$?
set -e
[ -n "$out" ] && echo "$out"
if [ "$rc" -ne 0 ]; then
  echo "::error::signature étape 1 (completeness_pre) échouée (exit $rc)" >&2
  exit 1
fi
printf '%s' "$out" | grep -q '"ok":true' \
  || { echo "::error::signature étape 1 (completeness_pre) échouée" >&2; exit 1; }
