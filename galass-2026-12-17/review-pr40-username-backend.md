# Pre-merge review — Galass_backend PR #40 (fix/username-lowercase-2026-12-17)

## Objectif
Revue pre-merge STRICTEMENT EN LECTURE SEULE de la branche `fix/username-lowercase-2026-12-17` par rapport à `main` (PR #40 : normalisation en minuscules du `username` sur `profile_complete` Rider + Driver + Web).

## Règles strictes
- NE MODIFIE AUCUN FICHIER du dépôt et NE FAIS AUCUN COMMIT / PUSH.
- Vérifie le diff complet `git diff origin/main...HEAD` et la liste des fichiers modifiés `git diff --name-status origin/main...HEAD`.
- Vérifie :
  1. Absence totale de fichiers parasites (`task_done.md`, prompts, fichiers temporaires, secrets).
  2. La normalisation `strtolower(trim(...))` (ou équivalent) est bien appliquée AVANT la validation format/longueur, AVANT la règle d unicité en base, et AVANT la sauvegarde sur `Api/User/UserController.php`, `Api/Driver/DriverController.php` (et `User/UserController.php` si touché).
  3. Aucun effet de bord ou régression sur les validations existantes (caractères interdits, longueur min 6, unicité, null/empty).
  4. Qualité des tests ajoutés (`UsernameCaseNormalizationTest.php`) : prouvent-ils réellement le comportement sur les endpoints API Rider et Driver ?
- Exécute la suite PHPUnit complète (`cd core && php artisan test`).

## Sortie attendue (`task_done.md`)
Écris dans `task_done.md` :
- Première ligne : `{"status":"pass"}` si tout est propre et vert, sinon `{"status":"fail"}`.
- Verdict clair, fichiers revus, résultat exact PHPUnit, et tout blocage ou remarque éventuelle.
