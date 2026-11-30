# F2 (backend MS) — preuves par tests automatiques (ISATool), sans écrire de code

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (après le job F1).
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.
Règle assouplie (Papa 30/11 11:07) : preuve e2e/émulateur/Artemis → « test automatique vert (PHPUnit) au SHA d'intégration ».

## Critères visés
- Bridge-F4-1 (ajout/suppression/réordonnancement des arrêts) → test(s) API/feature des stops.
- Bridge-F4-3 (aperçu tarif `fare-and-distance` avec arrêts) → test feature fare-and-distance avec stops.
- Bridge-F17-3, ISC-F17-4, ISC-F18-2 (passage « course démarrée », statut côté Driver) → tests feature du cycle de course multistop.
- ISC-F4-6 : se ferme quand l'ISA Rider multistop est complet. Vérifier dans `LordThiouk/Galass_Rider` branche `integration/rider-ms-lot-20261129`, fichier `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` : 0 claim ISC/Bridge `[ ]`. Si oui → tick avec ce SHA Rider ; sinon ne pas cocher.

## Méthode, pour chaque critère
1. Chercher dans `tests/` les tests existants qui prouvent exactement la phrase du critère (grep sur stops, fare-and-distance, start, status…).
2. Les lancer : `php artisan test --filter=<Classe>` (ou `vendor/bin/phpunit --filter`). Si PHP/composer n'est pas disponible, l'installer (`sudo apt-get install -y php-cli php-sqlite3 php-mbstring php-xml php-curl` puis `composer install --no-interaction`). Si impossible → STOP pour tous, rapporter.
3. Vert et couvrant → `ISATool replace` de la ligne de preuve (« preuve : test automatique vert <Classe::méthode> au SHA d'intégration ») puis `ISATool tick` avec evidence = commande + résultat + `[@sha HEAD]`.
4. Aucun test couvrant, ou rouge → **ne rien cocher**, ne pas écrire de test, lister le manque (quel test serait à écrire).

## Ordre
1. `git rev-parse HEAD`. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
2. Critères un par un. Liste des ID avant/après identique.
3. S'il y a au moins un tick : commit `chore(isa): F2 preuves tests — backend MS`, **git push**. **STOP**.

## Anti
Pas de modification de code ni de tests. Pas de secret, pas d'adresse serveur. Pas main/merge/force/reset/revert. Doute → ne coche pas. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, pour chaque critère : test(s), résultat, coché ou manque ; comptes avant/après.
