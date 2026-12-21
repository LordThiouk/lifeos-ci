# Nettoyage avant merge — fix/isc15-replay-speech-rule-2026-11-16

Tu travailles sur LordThiouk/antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` (déjà checkout, historique complet disponible, `origin/main` présent).
Règle de Papa : supprimer TOUS les fichiers de travail et ne garder que les fichiers produit + l'ISA `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

## Interdits
- Ne modifie, ne supprime ni ne reformate JAMAIS `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md` (ni à la main, ni par outil).
- N'écris jamais sur main, ne réécris pas l'historique (pas de rebase, pas de reset, pas de force), pas de push, pas de merge de PR (le workflow pousse).
- Ne supprime AUCUN autre fichier que ceux listés à l'étape 2. Ne touche pas aux fichiers produit (api/, scripts/, data/, tools/, docs/, migrations/, tests, fixtures).

## Étape 1 — Mise à jour depuis main
Essaie `git merge origin/main` (message par défaut). Si les conflits sont triviaux, résous-les en gardant les changements produit de la branche et en intégrant ceux de main sans rien perdre ; ne résous JAMAIS un conflit sur l'ISA en l'éditant à la main : en cas de conflit sur l'ISA, annule (`git merge --abort`) et signale-le.
Si la commande `git merge` est refusée par la politique de l'environnement, NE LA CONTOURNE PAS (pas de pull, rebase, cherry-pick ni autre détour) : note « merge refusé » et passe à l'étape 2.
Conflits connus avec main sur : api/tests/capture/test_preannot_pipeline.py et scripts/corpus/preannot/README.md. Résous-les en gardant les ajouts de la branche (tests/README maison) ET ceux de main ; vérifie que le fichier de test reste valide Python (python -m py_compile).

## Étape 2 — Suppression des fichiers de travail (git rm, liste exhaustive)
- `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/COMPLETENESS.yml`
- `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.html`
- `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/fullrun-carry.json`

Commande : `git rm -- <chaque fichier ci-dessus>` puis vérifie avec `git ls-files` qu'aucun n'existe plus, et que `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md` est toujours présent et inchangé (`git diff --stat HEAD~1 -- MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md` doit être vide pour ton commit).

## Étape 3 — Tests
Dans api/ : `uv run pytest tests/capture -q` (ou `python -m pytest tests/capture -q`). Certains tests peuvent exiger des fichiers audio absents : distingue clairement les échecs préexistants (compare avec le résultat des mêmes tests sur HEAD avant tes modifications) des échecs causés par ton changement.
Tu dois rapporter honnêtement le résultat réel (commande, nombre de tests passés/échoués). Si l'outil est absent ou les tests ne peuvent pas tourner, dis-le tel quel : ne prétends jamais qu'ils passent.

## Étape 4 — Commit
Un commit unique, message : `chore: retire les fichiers de travail (PROMPT/carry/etc.) avant merge`. Pas de push (le workflow s'en charge).

## Fin
Écris /tmp/task_done.md, 1re ligne {"status":"pass"} ou {"status":"fail"}, puis : SHA du commit, liste exacte des fichiers supprimés (git show --stat --name-status HEAD), état du merge de main (fait / refusé par la politique / conflits restants avec fichiers), résultat réel des tests.
