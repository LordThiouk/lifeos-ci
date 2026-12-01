# Build fix — Exposer `offer_timeout` dans `DriverController.php` (ISC-81 Galass_Driver)

## Objectif
L'audit Forge sur `Galass_Driver` (`MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`, critère `ISC-81`) a bloqué parce que le backend `DriverController.php` ne renvoie pas le champ `offer_timeout` dans la charge utile d'offre de course envoyée au chauffeur (le client retombe donc sur son défaut local 30 s au lieu de la durée serveur).

## Travail à faire (strictement borné)
1. Cherche dans `app/` et `config/` la durée serveur d'expiration d'une offre chauffeur (`offer_timeout`, `45`, timeout offre / pending ride / ride request dans `DriverController.php` et événements broadcast / push associés).
2. Expose `offer_timeout` (entier en secondes, valeur réelle de la config/constante serveur) dans les réponses/payloads d'offre de course de `DriverController.php` consommés par `Galass_Driver` (`offer_timeout` attendu par `offer_countdown_test` côté Flutter), sans casser aucun champ existant.
3. Ajoute un test PHPUnit ciblé qui vérifie que `offer_timeout` est bien renvoyé avec la durée serveur attendue (test rouge avant ou vérifié sur le contrôleur réel).
4. Lance la suite PHPUnit complète et vérifie 0 échec.
5. Vérifie `gitleaks` (0 secret), commite et pousse uniquement sur la branche courante (`integration/ms-lot-20261129`, jamais `main`).
6. Écris `/tmp/task_done.md` avec en 1re ligne exacte `{"status":"pass"}` (ou `{"status":"fail"}` si bloqué), suivi du SHA poussé, des fichiers modifiés, de la valeur exacte de `offer_timeout` et du résultat PHPUnit.
