# Tâche — Synchroniser `Environment.version` avec `pubspec.yaml` (`version_sync_test.dart`) en TDD

## Contexte
Sur `Galass_Rider@main`, `flutter test` échoue uniquement sur `test/unit/version_sync_test.dart` (`ISC-9 version sync (Environment vs pubspec) Environment.version equals pubspec SemVer name`) depuis le bump `v1.1.4`.

## Objectif strict (TDD rouge → vert)
1. Exécuter `flutter pub get` puis `flutter test test/unit/version_sync_test.dart` AVANT toute modification et consigner la preuve **ROUGE** exacte.
2. Inspecter `test/unit/version_sync_test.dart`, `pubspec.yaml` et le fichier définissant `Environment.version` (probablement `lib/environment.dart`).
3. Aligner `Environment.version` sur la version SemVer de `pubspec.yaml` (sans changer `pubspec.yaml`).
4. Exécuter :
   - `flutter test test/unit/version_sync_test.dart` (preuve **VERT**)
   - `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 erreur)
   - `flutter test` complet (100 % des tests doivent passer, 0 failed)
5. Éléments obligatoires :
   - Ajouter une ligne dans `CHANGELOG.md` (section `[Unreleased]` / Fixed : synchro `Environment.version` avec `pubspec.yaml`).
   - Mettre à jour `docs/CODEMAPS/` si un codemap couvre la config/version (sinon le préciser).
   - Garder `test/unit/version_sync_test.dart` vert (ajouter un cas si nécessaire).
6. Ne pas pousser ni ouvrir de PR toi-même : committe en local et écris `task_done.md` avec `{"status":"pass"}` et les sorties réelles rouge → vert.