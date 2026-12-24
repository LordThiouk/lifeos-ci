# ISA moteur d'empreintes : report d'ISC-12 et libellé d'ISC-4 (décisions Papa du 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `f4eafe8cc5aba62c2ec58eb70926d0ed1bdbf6a1`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un autre fichier, éditer l'ISA autrement que par ces commandes, lancer un
build, un test ou une revue, écrire le carry, réécrire l'historique (`reset`, `amend`, `rebase`), pousser, merger, afficher un
secret. Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)"
[ "$(git rev-parse HEAD)" = f4eafe8cc5aba62c2ec58eb70926d0ed1bdbf6a1 ] || { echo "tête inattendue"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -- MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md; echo "ÉCHEC, ISA restaurée"' ERR
set -euo pipefail
ISA=MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md
T="bun $OUTIL"
$T verify "$ISA"
$T replace "$ISA" --old "anchors_to: derived: complémentarité CQT" --new "anchors_to: derived: complémentarité CQT [scope:phase-2 — décision Papa 2026-12-24, second moteur CQT et union reportés]"
$T replace "$ISA" --old "| ISC-4 | performance | ingestion d'un mois de fenêtres puis 10 000 requêtes chronométrées |" --new "| ISC-4 | performance | ingestion d'un mois de fenêtres puis 200 requêtes chronométrées |"
$T replace "$ISA" --old "check: ingestion d'un mois de fenêtres puis 10 000 requêtes chronométrées ·" --new "check: ingestion d'un mois de fenêtres puis 200 requêtes chronométrées ·"
$T append "$ISA" --section "Decisions" --text "- 2026-12-24 (décision Papa) : ISC-12 (second moteur CQT et union) est reporté en phase 2, non construit maintenant. Le libellé d'ISC-4 passe de 10 000 à 200 requêtes, comme engine/tests/test_index_perf.py. Seuils inchangés, aucun critère coché par cette décision."
$T verify "$ISA"
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(grep -cE '^- \[x\] \*\*ISC' "$ISA")" = 18 ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "6 5" ]
trap - ERR
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): ISC-12 en phase 2, ISC-4 sur 200 requêtes (décisions Papa 2026-12-24)"
git show --stat HEAD | tail -3
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
