# Mission : Revue pré-merge (lecture seule sur le code) de Galass_Driver PR #26 (Shorebird)

## Règles strictes
- Ne modifie **aucun** fichier du dépôt, ne fais **aucun** `git commit` ni `git push`.
- **Obligatoire pour terminer le job CI :** à la toute fin, écris le fichier `task_done.md` à la racine avec ton rapport complet (il sert uniquement de signal de fin pour `lifeos-ci/task.yml` et ne doit pas être commité).
- **Flutter épinglé à `3.44.8`** (JAMAIS `3.50.1`), installé dans `/tmp/flutter-sdk` en dehors du dépôt si absent.

## Étapes rapides (objectif < 5 min)
1. `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD` : vérifie que seuls les 5 fichiers attendus sont touchés :
   - `shorebird.yaml` (`app_id: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93`, `flavors:` `android-production: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93` et `ios-production: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93`, `auto_update: true`)
   - `pubspec.yaml` (`- shorebird.yaml` dans `flutter: -> assets:`)
   - `CHANGELOG.md` (entrée du 2026-12-17)
   - `docs/CODEMAPS/` (cohérent)
   - `test/shorebird_config_test.dart` (pas de fichier parasite ni secret)
2. Exécute avec Flutter `3.44.8` (`/tmp/flutter-sdk/bin/flutter`) :
   - `/tmp/flutter-sdk/bin/flutter --version`
   - `/tmp/flutter-sdk/bin/flutter pub get`
   - `/tmp/flutter-sdk/bin/flutter test test/shorebird_config_test.dart`
   - `/tmp/flutter-sdk/bin/flutter analyze test/shorebird_config_test.dart`
3. Poste la revue en commentaire sur la PR #26 (`gh pr comment 26 --repo LordThiouk/Galass_Driver --body "..."`) si `gh` est authentifié (sinon note-le sans bloquer).
4. Écris `task_done.md` à la racine contenant :
   - `git diff --stat origin/main...HEAD`
   - la **sortie brute** de `flutter test test/shorebird_config_test.dart`
   - le verdict final : `VERDICT: PASS` ou `VERDICT: FAIL`.
5. Arrête-toi immédiatement dès que `task_done.md` est écrit.