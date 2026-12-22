#!/usr/bin/env bash
# Test : aditi-ui (Designer) sauté si l'ISA déclare 0 claim UI, conservé sinon.
# Détecteur (isa-ui-scope.sh) + câblage statique (fr-build-parallel → fr-build-feature).
# Aucun réseau.
# shellcheck disable=SC2015,SC2016  # idiomes dépôt (A && B || C ; littéraux markdown)
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
det="$root/opencode/isa-ui-scope.sh"
bf="$root/.github/workflows/fr-build-feature.yml"
bp="$root/.github/workflows/fr-build-parallel.yml"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0
ko() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }

scope() { bash "$det" "$1" 2>/dev/null; }
expect() { # nom attendu fichier
  local got
  got=$(scope "$3")
  if [ "$got" = "$2" ]; then ok "$1 → $2"; else ko "$1 : attendu $2, obtenu '$got'"; fi
}

# --- 0 écran / 0 claim UI → none ------------------------------------------------
printf '%s\n' '- **ui** → Designer : aucun écran dans le périmètre de cette ISA.' \
  '- **code** → Engineer : moteur et tests.' > "$tmp/bullet-none.md"
expect "puce « aucun écran »" none "$tmp/bullet-none.md"

printf '%s\n' '| ISC-1 | `a.py` | **code** → Engineer | pytest |' \
  'Total : 12/12 claims `code`, 0 claim UI ; Designer non sollicité.' > "$tmp/table-none.md"
expect "table 12/12 code, 0 claim UI" none "$tmp/table-none.md"

printf '%s\n' 'Plan de clôture : carte 8 items code / 0 ui.' > "$tmp/zero-ui.md"
expect "« 0 ui »" none "$tmp/zero-ui.md"

printf '%s\n' 'ui_scope: none' '- **ui** → Designer : écran de liste' > "$tmp/marker-none.md"
expect "marqueur explicite none l'emporte" none "$tmp/marker-none.md"

# --- ≥ 1 claim UI → ui -----------------------------------------------------------
printf '%s\n' '| ISC-1 | `list.tsx` | **ui** → Designer | capture |' \
  '| ISC-2 | `api.py` | **code** → Engineer | pytest |' > "$tmp/table-ui.md"
expect "table avec une ligne ui" ui "$tmp/table-ui.md"

printf '%s\n' 'Dispatch map — doc: a, b. ui: tableau de bord' > "$tmp/inline-ui.md"
expect "« ui: … » en ligne" ui "$tmp/inline-ui.md"

printf '%s\n' '3 claims ui sur 10.' > "$tmp/count-ui.md"
expect "« 3 claims ui »" ui "$tmp/count-ui.md"

printf '%s\n' 'ui_scope: ui' 'Total : 0 claim UI' > "$tmp/marker-ui.md"
expect "marqueur explicite ui l'emporte" ui "$tmp/marker-ui.md"

printf '%s\n' 'Total : 0 claim UI' '| ISC-9 | `x.tsx` | **ui** → Designer | capture |' > "$tmp/conflict.md"
expect "conflit positif+négatif → ui (prudent)" ui "$tmp/conflict.md"

# --- rien de déclaré → ui (fail-safe) -------------------------------------------
printf '%s\n' '# ISA sans dispatch map' 'Texte libre.' > "$tmp/silent.md"
expect "rien déclaré → ui (fail-safe)" ui "$tmp/silent.md"

# --- erreurs ----------------------------------------------------------------------
bash "$det" "$tmp/absent.md" >/dev/null 2>&1 && ko "ISA absente acceptée" || ok "ISA absente refusée"
bash "$det" >/dev/null 2>&1 && ko "sans argument accepté" || ok "sans argument refusé"

# --- câblage statique -------------------------------------------------------------
grep -q "has_ui:" "$bf" || ko "fr-build-feature : input has_ui absent"
grep -Eq "^  aditi_ui:" "$bf" || ko "aditi_ui absent"
awk '/^  aditi_ui:/{f=1;next} /^  [a-z_]+:/{f=0} f&&/^    if:/' "$bf" | grep -q "has_ui != 'false'" \
  && ok "aditi_ui gardé par has_ui" || ko "aditi_ui non gardé par has_ui != 'false'"
awk '/^  engineer:/{f=1;next} /^  [a-z_]+:/{f=0} f&&/^    if:/' "$bf" \
  | grep -q "needs.aditi_ui.result == 'skipped'" \
  && ok "engineer accepte aditi_ui sauté (has_ui=false uniquement)" || ko "engineer ne gère pas aditi_ui sauté"
awk '/^  engineer:/{f=1;next} /^  [a-z_]+:/{f=0} f&&/^    if:/' "$bf" | grep -q "inputs.has_ui == 'false'" \
  || ko "engineer : saut permis sans has_ui == 'false'"
grep -q 'default: "true"' "$bf" || ko "has_ui doit valoir true par défaut (comportement historique)"
grep -q "isa-ui-scope.sh" "$bp" || ko "fr-build-parallel n'appelle pas isa-ui-scope.sh"
n_calls=$(grep -c "uses: ./.github/workflows/fr-build-feature.yml" "$bp")
n_pass=$(grep -c "has_ui: \${{ needs.plan.outputs.has_ui }}" "$bp")
[ "$n_calls" -ge 1 ] && [ "$n_calls" -eq "$n_pass" ] \
  && ok "has_ui transmis par les $n_calls vagues" || ko "has_ui transmis par $n_pass vagues sur $n_calls"
grep -q "has_ui: \${{ steps.build.outputs.has_ui }}" "$bp" || ko "plan n'expose pas has_ui"

# Détecteur générique : aucun nom produit ni chemin métier en dur.
if grep -Eiq 'antenly|galass|fr-04|fingerprint' "$det"; then ko "détecteur non générique"; else ok "détecteur générique"; fi

[ "$fails" -eq 0 ] && { echo "isa-ui-scope-test : OK"; exit 0; }
echo "isa-ui-scope-test : $fails échec(s)" >&2
exit 1
