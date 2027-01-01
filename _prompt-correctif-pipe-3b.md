# Petit correctif ShellCheck — PR #143 lifeos-ci

## Contexte
- Dépôt LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (PR #143, brouillon). La passe 3 (commit 8d852df) a ajouté la détection des features à preuves humaines seulement (`scope:human`).
- La CI « scripts » de la PR échoue à l'étape ShellCheck : `opencode/isa-features.sh`, variable `wanted` utilisée comme tableau alors qu'elle reçoit une chaîne (SC2178 et SC2128, lignes ~599 et ~602).

## À faire
1. Corriger ce code proprement (variable distincte pour le tableau, ou chaîne traitée comme chaîne), sans changer le comportement des trois correctifs de la passe 3.
2. Lancer ShellCheck sur tous les scripts modifiés par la PR et la suite de tests scripts du dépôt (run-all) : tout doit être vert. Donner les compteurs pass/fail.
3. Ne jamais toucher `models.txt`, `tools/annotation-clips`, `tools/engine-bench`.
4. Un seul commit sur cette branche, push normal (jamais de force-push, jamais main, pas de merge). Supprimer ce fichier prompt dans ce commit.
