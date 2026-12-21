# Tâche — Corriger l'erreur `flutter analyze` sur `PR #65` (`feat/settings-app-version`) et prouver TDD rouge → vert

## Contexte
La branche `Galass_Rider@feat/settings-app-version` (PR #65) échoue sur `galass-ci` dès `flutter analyze` :
`error • The getter 'tr' isn't defined for the type 'String' • lib/presentation/screens/profile_and_settings/widgets/app_version_label.dart:21:21 • undefined_getter`

## Objectif strict (TDD rouge → vert)
1. Exécuter `flutter pub get`, puis `flutter analyze --no-fatal-infos --no-fatal-warnings` et `flutter test test/presentation/screens/profile_and_settings/widgets/app_version_label_test.dart` (ou le chemin exact du test `app_version_label_test.dart`) AVANT toute modification et consigner la preuve **ROUGE**.
2. Corriger `lib/presentation/screens/profile_and_settings/widgets/app_version_label.dart` (importer `package:get/get.dart` ou utiliser la convention exacte de traduction du projet, et vérifier l'affichage juste avant le bouton Déconnexion).
3. Vérifier que le test ciblé `app_version_label_test.dart` couvre réellement l'affichage dynamique de la version (et l'ordre avant Déconnexion si testable) et qu'il passe :
   - `flutter analyze --no-fatal-infos --no-fatal-warnings` → 0 erreur
   - `flutter test <chemin_app_version_label_test.dart>` → **VERT**
   - `flutter test` complet → consigner le bilan exact (noter que `version_sync_test.dart` est un échec préexistant sur `main` corrigé dans une autre PR ; aucun autre test ne doit échouer).
4. Vérifier que `CHANGELOG.md` et `docs/CODEMAPS/app.md` sont à jour et propres.
5. Ne pas pousser ni ouvrir de PR toi-même : committe en local et écris `task_done.md` avec `{"status":"pass"}` et les preuves réelles rouge → vert.