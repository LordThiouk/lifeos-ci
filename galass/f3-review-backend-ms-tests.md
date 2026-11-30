# F3 revue (backend MS) — revue en LECTURE SEULE de la branche de tests

Dépôt `Galass_backend`, branche **`feat/f3-backend-ms-tests-20261130`** (pointe `80fef2d93`, parent `ca73679c1` = intégration ` integration/ms-lot-20261129`).
Diff à relire : `git diff ca73679c1..HEAD` = 3 fichiers de tests seulement :
- `core/tests/Feature/MultiStop/MultiStopRiderStopsCompositionTest.php`
- `core/tests/Feature/MultiStop/RiderMultiStopProgressionContractTest.php`
- `core/tests/Feature/MultiStop/DriverRideStartStatusTest.php`
Critères visés (phrase exacte dans `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`, lecture seule) : Bridge-F4-1 (ajout/suppression/réordonnancement des arrêts), Bridge-F17-3 (cohérence Rider des arrêts et statuts), ISC-F17-4, ISC-F18-2 (RIDE_RUNNING renvoyé et diffusé).

## Mission : revue, PAS de modification
**Aucun commit, aucune modification de fichier, aucune écriture d'ISA, aucun push.** Tu écris seulement `/tmp/task_done.md` (le rapport).

## Points à vérifier (donner pour chacun PASS / FAIL / DOUTE + la ligne de preuve)
1. Le diff ne touche ni `app/`, ni `routes/`, ni `database/migrations/`, ni une ISA (`git diff --name-only ca73679c1..HEAD`).
2. Pour chacun des 4 critères : le test vérifie un **vrai comportement** (appel HTTP/contrôleur, lecture en base, événement émis), pas une tautologie (assertTrue(true), valeurs recopiées du test, mock qui renvoie ce qu'on attend). Citer le test et ce qu'il asserte.
3. Chaque test est **capable d'échouer** : identifier l'assertion qui casserait si le comportement changeait. Si possible, le prouver sans modifier le dépôt : lancer le test, puis dans une copie jetable (`cp -r` hors dépôt, ou `git stash`-free) casser le comportement et constater le rouge. Sinon : DOUTE motivé.
4. Les tests sont déterministes (pas de temps réel, pas d'ordre aléatoire, pas de réseau) et suivent le style des tests existants.
5. Lancer : `php artisan test --filter=MultiStop` puis la suite complète `php artisan test` ; reporter les nombres (tests, assertions, échecs, déprécations). Attendu par l'opérateur : 4 nouveaux tests / 53 assertions ; suite 350 tests / 2380 assertions / 0 échec.
6. Aucun secret, token, adresse serveur ou identifiant réel dans les fichiers ajoutés.
7. Les cas non couverts ou ambigus : lister.

## Rapport (`/tmp/task_done.md`)
Verdict global : **OK pour merge** / **OK avec réserves** / **NON**, puis le tableau des 7 points. Séparer **PROUVÉ** (sorties d'outils) et **INTERPRÉTÉ** (jugement). Ne rien afficher de secret.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Timeout/quota → écrire ce qui est fait dans le rapport et STOP.
