# F3 (backend MS) — écrire les tests manquants (branche de travail, aucun tick)

Dépôt `Galass_backend`. La branche de travail **`feat/f3-backend-ms-tests-20261130`** existe déjà (créée à partir de `integration/ms-lot-20261129`, pointe `ca73679c1`) : c'est la branche checkoutée dans ce job. Travailler et committer **directement sur la branche courante**, ne pas créer ni changer de branche (le workflow refuse toute autre branche modifiée). Ne rien pousser sur l'intégration.
ISA (lecture seule) : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.
Go Papa 30/11 22:14 : écrire les tests qui prouvent les critères encore ouverts (règle assouplie : preuve = test automatique vert au SHA d'intégration).

## Critères visés (lire la phrase exacte de chacun dans l'ISA)
- Bridge-F4-1 : ajout, suppression et réordonnancement des arrêts d'une course (API).
- Bridge-F17-3 : cohérence côté Rider des arrêts et statuts multistop (réponse API attendue par le Rider pour les claims ISC-F4-18/19/20).
- ISC-F17-4 : la preuve demandée par la ligne (test automatique au SHA d'intégration).
- ISC-F18-2 : passage à « course démarrée » côté Driver (statut RIDE_RUNNING renvoyé et diffusé).
Hors scope : ISC-F4-6 (déjà coché), Bridge-F4-3 (déjà coché).

## Méthode
1. `git rev-parse HEAD`. Lire les tests existants (`tests/Feature`, `MultiStopFareTest` etc.) et les routes/contrôleurs concernés.
2. Pour chaque critère : écrire **un** test feature (PHPUnit/Pest), dans le style des tests existants, avec la base sqlite de test. Le test doit d'abord échouer si le comportement manque. **Ne modifier aucun code applicatif** (`app/`, `routes/`, `database/migrations/`). Si un test ne peut passer qu'en changeant le code → s'arrêter pour ce critère, et noter le bug trouvé.
3. Lancer toute la suite (`php artisan test`) : aucune régression. Installer PHP/composer si besoin ; créer les dossiers de cache Laravel manquants (`storage/framework/{cache,sessions,views}`, `bootstrap/cache`).
4. Commit `test(ms): F3 tests Bridge-F4-1 / F17-3 / F17-4 / F18-2` puis **git push** de la branche `feat/f3-backend-ms-tests-20261130`. **STOP**.

## Anti
**Aucun tick, aucune écriture d'ISA.** Pas de push sur l'intégration ni sur main, pas de merge, pas de force-push, reset ou revert. Pas de secret, pas d'adresse serveur. Timeout/quota → commit + push de ce qui est vert, puis STOP.

## Après
`/tmp/task_done.md` : SHA de départ et d'arrivée, et pour chaque critère : le fichier et la méthode de test, s'il est vert, ou le manque ou bug trouvé ; enfin le résultat de la suite complète.
