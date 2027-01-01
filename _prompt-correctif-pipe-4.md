# Correctif pipeline lifeos-ci — passe 4 : contrôle des tests bruts dans un job séparé

## Contexte
- Dépôt LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (PR #143, brouillon, base `feat/ffmpeg-version-produit`). Passes 1 à 3 poussées, CI « scripts » verte (run 53118284329).
- Problème réel (PR antenly #105, F2, run 53117297118) : dans `.github/workflows/_agent-run.yml`, le job unique a `timeout-minutes: 110`. Il contient à la fois opencode (le relecteur, ici Silas, ~67 min) ET le contrôle mécanique des tests bruts (`opencode/verify-raw-tests.sh run` puis `gate`, lignes ~1954-2090, tests F2 d'environ 20 min chacun). Silas a conclu PASS à 10:16, puis le job a été annulé à 10:58 par la limite de 1 h 50 pendant les tests bruts → verdict BLOCK sans preuve de défaut.
- Décision de Papa (01/01 14:42) : le contrôle des tests bruts doit tourner dans un job séparé, avec sa propre limite.

## À faire (générique, pour tous les rôles verify/max qui utilisent la porte des tests bruts)
1. Sortir l'exécution des tests bruts (`verify-raw-tests.sh run` + `gate` + empty-hash et ce qui en dépend) dans un job dédié de `_agent-run.yml`, qui dépend (`needs:`) du job opencode, avec son propre `timeout-minutes` (piloté par l'input `raw_test_timeout_minutes`, défaut 45, plafond 110) et sa propre marge.
2. Passer entre les deux jobs ce dont la porte a besoin (verdict du relecteur, hash de commande, fichier de commandes, SHA cible…) via `outputs`/artefacts, sans `GITHUB_ENV` partagé et sans exposer de secret dans les sorties publiques. Garder l'isolation actuelle (copie root-owned des outils, PATH minimal, l'agent ne peut pas modifier le script de la porte).
3. Le verdict final (écriture sur verify/*/max/*, signature, notification OC_NOTIFY) doit être produit APRÈS le job des tests, en combinant verdict du relecteur + résultat de la porte, avec exactement les mêmes règles qu'aujourd'hui (y compris : feature à preuves humaines seulement = 0 commande acceptée ; échec sans verdict ne relance pas de build et n'efface pas un PASS). Une seule notification de fin par job logique, envoyée à la toute fin.
4. Si le job des tests est coupé par sa limite : BLOCK explicite « tests bruts non terminés (limite) », jamais PASS, et ne pas effacer un ancien PASS.
5. Mettre à jour les workflows appelants (fr-verify-*.yml, fr-verify-parallel, max, isa-pipeline) si nécessaire pour que les inputs passent.

## Règles
- Ne jamais modifier `models.txt` ; ne pas toucher `tools/annotation-clips` ni `tools/engine-bench`.
- Ajouter/adapter les tests dans `opencode/tests/` (dont verify-workflow-test.sh) ; ShellCheck + actionlint + suite run-all verts. Donner les compteurs pass/fail.
- Commits sur cette branche uniquement, push normal, jamais de force-push, jamais main, pas de merge.
- Supprimer ce fichier prompt dans le dernier commit.

## Preuves à rendre
- SHA des commits, résumé d'une ligne par changement, nom et timeout du nouveau job.
- Compteurs de tests.

## REPRISE (run 53153580528 coupé à 90 min)
- Un travail partiel est déjà sur la branche (commit f9c21e40 « partial work » : jobs `raw-tests` et `finalize` dans `_agent-run.yml`, tests adaptés). NE PAS repartir de zéro : relire ce travail, le vérifier contre les points 1 à 5 ci-dessus, finir ce qui manque, corriger ce qui est faux.
- Priorité : que ShellCheck, actionlint et la suite run-all passent. Faire des commits intermédiaires dès qu'un morceau est vert.
- Dernier commit : supprimer ce fichier prompt.
