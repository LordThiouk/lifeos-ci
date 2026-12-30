#!/usr/bin/env bash
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in cf639499*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
bun "$OUTIL" untick "$ISA" --isc ISC-13 --reason "Écoute de Papa du 2026-12-30 sur 12 événements ajoutés (mesure https://github.com/LordThiouk/lifeos-ci/actions/runs/52665392213, commit 7c2028fd) : seuls 1 à 3 extraits nettement justes, les événements ajoutés de 1 s ou plus sont majoritairement faux ; la mesure vérifiait que rien ne disparaît, pas que les événements sont justes"
bun "$OUTIL" append "$ISA" --section Decisions --text "- 2026-12-30 (Papa, Dakar) : ne pas recocher ISC-13 et ne pas lancer la chaîne ; diagnostic des étiquettes pub et jingle sans changer le produit, puis choix d'une option par Papa et nouvelle écoute. L'écoute contredit les événements de 1 s ou plus de l'option A."
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 8/9$' "$ISA"
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): ISC-13 décoché après l'écoute de Papa [skip ci]"
git log --oneline -1
