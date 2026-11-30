# Tâche : galass-phpunit-retest — PHPUnit sur PR 0 et PR 1, aucune écriture

Dépôt : LordThiouk/Galass_backend
Branche déjà poussée (ne pas la modifier) : `fix/pr1-isc39-test-ev-20261130`

Tu n'as qu'une mission : jouer deux fichiers PHPUnit et coller leur sortie brute. Aucun commit, aucun push, aucune modification de fichier suivi.

## Interdit
- Aucune modification de fichier suivi, aucun `chmod` de fichier suivi, aucun commit, aucun push, aucun force-push, aucun merge, aucune PR, aucun déploiement, jamais main/master.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging. N'affiche pas `.env`.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build`, `vendor`. Arrête-toi après deux recherches vides.
- Pas de `sudo` (refusé par les permissions).

## Leçons du run précédent (à appliquer)
- `core/vendor/bin/phpunit` est en mode 644 : `./vendor/bin/phpunit` donne « Permission denied ». Lance **`php vendor/bin/phpunit …`** (le binaire `php` est présent sur le runner : PHP 8.5.x).
- Si le premier run sort `ERRORS!` / `Assertions: 0`, crée seulement les dossiers **non suivis** Laravel : `core/storage/framework/{cache,sessions,views}` et `core/storage/logs`, puis relance. Ne touche à aucun fichier suivi.
- Si `php` ou `composer` est absent : ne tente pas `sudo`. Dis clairement « PHP/composer absent, installation impossible sans sudo » et arrête-toi.

## Marche à suivre
1. `command -v php && php -v`. Si php manque : arrête-toi comme ci-dessus.
2. **Test A — PR 0**, fichier `core/tests/Feature/Api/E2eKycAdminHelperTest.php`, SHA de `origin/fix/pr0-staging-code-to-integration-20261130`.
   - `git fetch origin fix/pr0-staging-code-to-integration-20261130`
   - crée un worktree local (hors du dépôt suivi), ex. `git worktree add /tmp/pr0 origin/fix/pr0-staging-code-to-integration-20261130`
   - SHA A = `git -C /tmp/pr0 rev-parse HEAD`
   - depuis `/tmp/pr0/core/` : `php vendor/bin/phpunit tests/Feature/Api/E2eKycAdminHelperTest.php`
3. **Test B — PR 1**, fichier `core/tests/Feature/MultiStop/MultiStopStopCompletedEventTest.php`, sur la branche courante (ne change pas de branche).
   - SHA B = `git rev-parse HEAD` (doit être le tip de `fix/pr1-isc39-test-ev-20261130`)
   - depuis `core/` du checkout courant : `php vendor/bin/phpunit tests/Feature/MultiStop/MultiStopStopCompletedEventTest.php`
4. Pour chaque test, **affiche la sortie brute PHPUnit complète**, y compris les lignes `OK (N tests, M assertions)` ou `OK, but there were issues!` ou `FAILURES!` / `ERRORS!` et la ligne `Tests: … Assertions: …`.
5. `git status --porcelain` sur le checkout et sur le worktree : doit rester sans fichier suivi modifié. Puis arrête-toi.

## Rapport final (obligatoire, tel quel)
Pour A et pour B :
- SHA testé (40 caractères)
- commande exacte
- sortie brute PHPUnit (pas seulement un résumé)
- verdict : VERT (OK / OK but issues, zéro FAILURE/ERROR) ou ROUGE
