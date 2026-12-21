# Tâche — Résoudre le conflit de merge avec `origin/main` sur `fix/rider-add-stop-map` (PR #67)

## Contexte
Les PR #65 et #66 viennent d'être fusionnées sur `main`, ce qui a créé un conflit de merge sur `fix/rider-add-stop-map` (probablement `CHANGELOG.md` et/ou `docs/CODEMAPS/app.md`).

## Objectif strict
1. `git fetch origin main` puis `git merge origin/main` sur la branche courante `fix/rider-add-stop-map`.
2. Résoudre proprement tous les conflits en conservant intégralement les ajouts de `main` ET ceux de la PR #67 (sans perdre aucune entrée de `CHANGELOG.md` ni règle de `docs/CODEMAPS/`).
3. Vérifier `flutter pub get`, `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 erreur) et les tests ciblés de la PR #67 (`flutter test test/unit/add_stop_map_test.dart` ou tout test ajouté par la PR #67).
4. Commiter la résolution en local et écrire `task_done.md` avec `{"status":"pass"}` et les sorties réelles. Ne pas pousser toi-même.