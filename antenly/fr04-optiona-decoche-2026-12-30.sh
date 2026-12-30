#!/usr/bin/env bash
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in 3bc392d4*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
bun "$OUTIL" untick "$ISA" --isc ISC-13 --reason "Max F0 https://github.com/LordThiouk/lifeos-ci/actions/runs/52659480892 : une répétition reconnue jingle de moins de 1 s est absorbée par le lissage avant la protection pub/jingle ; le test et la mesure ne passent pas par le lissage"
bun "$OUTIL" append "$ISA" --section Decisions --text "- 2026-12-30 (Papa, Dakar) : option A. Une pub ou un jingle reconnu de moins de 1 s est gardé comme événement (classe, début, fin, raison), sans créer de segment. ISC-7 et ISC-13 restent vrais et leur texte ne change pas. Constat d'origine : Max F0 https://github.com/LordThiouk/lifeos-ci/actions/runs/52659480892."
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 8/9$' "$ISA"
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): ISC-13 décoché et décision option A (pubs et jingles courts en événements) [skip ci]"
git log --oneline -1
