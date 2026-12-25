# ISA fr-04 : rouvrir ISC-5, ISC-8 et ISC-10 (décision Papa du 2026-12-25)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `e8e1260914f98515ec41118f07fed99451961b81`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher une ISC, toucher une autre ISC, modifier un autre fichier, éditer l'ISA autrement que par ces commandes,
lancer un build, un test, une mesure ou une revue, réécrire l'historique (`reset`, `amend`, `rebase`), pousser, merger,
afficher un secret. Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)"
[ "$(git rev-parse HEAD)" = e8e1260914f98515ec41118f07fed99451961b81 ] || { echo "tête inattendue"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -- MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md; echo "ÉCHEC, ISA restaurée"' ERR
set -euo pipefail
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
T="bun $OUTIL"
$T verify "$ISA"
$T untick "$ISA" --isc ISC-5 --reason "audit du 2026-12-25 (décision Papa) : la preuve de la coche repose sur 5 frontières annotées dans 4 fichiers (F1 0,909). Sur le split train, 25 frontières dans 12 fichiers donnent F1 0,611 (11 appariées, précision 1,00, rappel 0,44), sous le seuil 0,85. Mesure : lifeos-ci run 51721524301, code au commit 8ba0dcb4."
$T untick "$ISA" --isc ISC-8 --reason "audit du 2026-12-25 (décision Papa) : test_other.py ne couvre que le post-filtre. En validation croisée sur le split train, le classifieur supervisé rend musique 8 segments autre sur 18 (cible 0). Mesure : lifeos-ci run 51721524301, code au commit 8ba0dcb4."
$T untick "$ISA" --isc ISC-10 --reason "audit du 2026-12-25 (décision Papa) : l'évaluateur ne contrôle que la couverture et le rappel, un drapeau toujours vrai obtient PASS. En validation croisée sur le split train : rappel 27/28, mais 411 fausses alertes sur 546 segments sans superposition annotée (75,3 %), précision 6,2 %. Mesure : lifeos-ci run 51721524301, code au commit 8ba0dcb4."
$T verify "$ISA"
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(grep -E '^- \[x\] \*\*ISC' "$ISA" | grep -oE 'ISC-[0-9]+' | sort -u | tr '\n' ' ')" != "" ]
[ "$(grep -cE '^- \[x\] \*\*ISC' "$ISA")" = 3 ]
[ "$(grep -cE '^- \[ \] \*\*ISC-(5|8|10)\*\*' "$ISA")" = 3 ]
grep -q '^phase: build$' "$ISA"
trap - ERR
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): rouvre ISC-5, ISC-8 et ISC-10 (audit du 2026-12-25, décision Papa)"
git show --stat HEAD | tail -3
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
