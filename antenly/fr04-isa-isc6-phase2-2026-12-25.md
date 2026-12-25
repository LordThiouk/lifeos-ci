# ISA fr-04 : ISC-6 reporté en phase 2 (décision Papa du 2026-12-25)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `5c3eed0c0c5bf35e4b1f2cec441cd9f7b23e5775`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un autre fichier, éditer l'ISA autrement que par ces commandes, lancer un
build, un test, une mesure ou une revue, écrire le carry, réécrire l'historique (`reset`, `amend`, `rebase`), pousser, merger,
afficher un secret. Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)"
[ "$(git rev-parse HEAD)" = 5c3eed0c0c5bf35e4b1f2cec441cd9f7b23e5775 ] || { echo "tête inattendue"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -- MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md; echo "ÉCHEC, ISA restaurée"' ERR
set -euo pipefail
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
T="bun $OUTIL"
$T verify "$ISA"
$T replace "$ISA" --old "Le type d'émission atteint 85 % d'exactitude sur les segments parlés. · type: metric" --new "Le type d'émission atteint 85 % d'exactitude sur les segments parlés. [scope:phase-2 — décision Papa 2026-12-25, meilleure piste à 64,6 % sur train] · type: metric"
$T append "$ISA" --section "Decisions" --text "- 2026-12-25 (décision Papa) : ISC-6 (type d'émission) est reporté en phase 2, seuil de 85 % inchangé, aucune coche. Mesure sur le split train corrigé (257 segments parlés, validation croisée par fichier) : 64,6 % au mieux (Whisper small + ECAPA + station), 54,9 % avec le type majoritaire de la station, aucune prière reconnue. Preuve : lifeos-ci run 51746129879, code au commit e8e12609."
$T verify "$ISA"
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(grep -cE '^- \[x\] \*\*ISC' "$ISA")" = 3 ]
[ "$(grep -cE '^- \[ \] \*\*ISC-6\*\*.*scope:phase-2' "$ISA")" = 1 ]
grep -q '^phase: build$' "$ISA"
trap - ERR
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): ISC-6 en phase 2 (décision Papa du 2026-12-25)"
git show --stat HEAD | tail -3
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
