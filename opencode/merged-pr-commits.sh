#!/usr/bin/env bash
# Liste les commits cités par une ISA, hors de l'historique, qui appartiennent à une PR fusionnée
# du même dépôt (cas d'une fusion squash : le commit d'origine n'est pas un ancêtre de HEAD).
#
#   GH_TOKEN=… opencode/merged-pr-commits.sh --repo <dir> --slug <propriétaire/dépôt> \
#       --isa <isa.md> --out <liste>
#
# Sortie : une ligne « <sha complet> <numéro de PR> » par commit reconnu, pour
# verify-mech-checks.sh --merged-commits. Séparé de ce script, qui exécute les tests de la cible :
# le jeton n'y entre jamais. Un commit inconnu, une PR non fusionnée ou une API en panne = pas de
# ligne, donc un refus plus loin. GH_BIN remplace gh dans les tests.
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
MAX_COMMITS=50

repo="" slug="" isa="" out=""
while [ "$#" -gt 0 ]; do
  [ "$#" -ge 2 ] || die "valeur manquante : $1"
  case "$1" in
    --repo) repo=$2 ;;
    --slug) slug=$2 ;;
    --isa) isa=$2 ;;
    --out) out=$2 ;;
    *) die "option inconnue : $1" ;;
  esac
  shift 2
done
[ -d "$repo" ] || die "--repo requis"
[ -f "$isa" ] || die "--isa requis"
[ -n "$out" ] || die "--out requis"
[[ "$slug" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "--slug propriétaire/dépôt requis"
gh=${GH_BIN:-gh}

mkdir -p "$(dirname "$out")"
: > "$out"
count=0
while IFS= read -r sha; do
  [ -n "$sha" ] || continue
  count=$((count + 1))
  if [ "$count" -gt "$MAX_COMMITS" ]; then
    echo "$PROG : plus de $MAX_COMMITS commits à chercher, les suivants seront refusés"
    break
  fi
  full=$("$gh" api "repos/$slug/commits/$sha" --jq .sha 2>/dev/null) || full=""
  if ! [[ "$full" =~ ^[0-9a-f]{40}$ ]] || [ "${full#"$sha"}" = "$full" ]; then
    echo "$sha : commit inconnu du dépôt"
    continue
  fi
  pr=$("$gh" api "repos/$slug/commits/$full/pulls" 2>/dev/null \
    | jq -r --arg slug "$slug" '[.[] | select(.merged_at != null
        and ((.base.repo.full_name // "") | ascii_downcase) == ($slug | ascii_downcase))
        | .number] | first // empty' 2>/dev/null) || pr=""
  if [[ "$pr" =~ ^[0-9]+$ ]]; then
    printf '%s %s\n' "$full" "$pr" >> "$out"
    echo "$sha : PR fusionnée #$pr"
  else
    echo "$sha : aucune PR fusionnée"
  fi
done < <(bash "$HERE/verify-mech-checks.sh" --repo "$repo" --isa "$isa" --list-unanchored)
