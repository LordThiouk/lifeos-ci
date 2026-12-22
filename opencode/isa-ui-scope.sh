#!/usr/bin/env bash
# Périmètre UI d'une ISA (générique, aucune connaissance produit).
#
#   opencode/isa-ui-scope.sh <ISA.md>
#     stdout : « ui » (au moins un claim/écran UI, ou indéterminé) ou « none »
#              (l'ISA déclare explicitement 0 claim UI / 0 écran).
#     stderr : une ligne « isa-ui-scope: <raison> ».
#
# Priorité des preuves :
#   1. Marqueur explicite `ui_scope: none|ui` (dernier gagnant) — autorité.
#   2. Preuve positive UI (hors lignes négatives) : `**ui**`, `ui →`, `ui:`, `[ui]`,
#      `scope:ui`, « N claim(s) ui » avec N ≥ 1                        → ui.
#   3. Déclaration négative : « 0 claim UI », « aucun claim UI », « aucun écran »,
#      « 0 écran », « no ui claim », « no screen »                     → none.
#   4. Sinon (rien de déclaré) : « ui » — fail-safe, le comportement historique
#      est conservé tant que la dispatch map ne déclare pas l'absence d'UI.
set -euo pipefail

die() { printf 'isa-ui-scope: %s\n' "$*" >&2; exit 2; }
[ "$#" -eq 1 ] || die "usage : isa-ui-scope.sh <ISA.md>"
isa=$1
[ -f "$isa" ] || die "ISA introuvable : $isa"

# 1. Marqueur explicite.
marker=$(grep -iE '^[[:space:]]*(-[[:space:]]*)?ui_scope:[[:space:]]*(none|ui)[[:space:]]*$' "$isa" \
  | tail -n 1 | sed -E 's/.*ui_scope:[[:space:]]*//I; s/[[:space:]]+$//' | tr '[:upper:]' '[:lower:]' || true)
if [ -n "$marker" ]; then
  printf 'isa-ui-scope: marqueur explicite ui_scope: %s\n' "$marker" >&2
  printf '%s\n' "$marker"
  exit 0
fi

neg_re='(^|[^[:alnum:]])((0|z(é|e)ro|aucun|aucune|no)[[:space:]]+(claims?[[:space:]]+)?(ui|(é|e)crans?|screens?)|(0|z(é|e)ro|aucun|aucune|no)[[:space:]]+(claims?[[:space:]]+)(ui|(é|e)cran|screen)s?|(0|z(é|e)ro|aucun|aucune)[[:space:]]+claims?[[:space:]]+ui)([^[:alnum:]]|$)'
pos_re='(\*\*ui\*\*|(^|[^[:alnum:]_])ui[[:space:]]*(→|->|:)|\[ui\]|scope:[[:space:]]*ui|([1-9][0-9]*)[[:space:]]+claims?[[:space:]]+ui)'

# Lignes négatives et positives (une ligne négative ne compte jamais en positif).
neg_lines=$(grep -iE "$neg_re" "$isa" || true)
pos_lines=$(grep -iE "$pos_re" "$isa" | grep -ivE "$neg_re" || true)

if [ -n "$pos_lines" ]; then
  printf 'isa-ui-scope: preuve positive UI (%s ligne(s))\n' "$(printf '%s\n' "$pos_lines" | wc -l | tr -d ' ')" >&2
  printf 'ui\n'
elif [ -n "$neg_lines" ]; then
  printf 'isa-ui-scope: 0 claim UI déclaré (%s ligne(s))\n' "$(printf '%s\n' "$neg_lines" | wc -l | tr -d ' ')" >&2
  printf 'none\n'
else
  printf 'isa-ui-scope: rien de déclaré, UI conservée (fail-safe)\n' >&2
  printf 'ui\n'
fi
