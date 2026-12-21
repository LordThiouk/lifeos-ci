# Tâche — Rejouer linéairement le commit de la PR #69 (`88bb50ee`) sur `fix/rider-version-sync-v2`

## Contexte
La branche `fix/rider-version-sync-v2` part de `main` (qui inclut #65 et #66). La PR #69 (`88bb50ee`, `Environment.version` `1.1.3` -> `1.1.4`) avait uniquement un conflit sur `CHANGELOG.md` et `docs/CODEMAPS/app.md`.

## Objectif strict (historique linéaire, ZÉRO commit de merge)
1. `git fetch origin fix/rider-version-sync`
2. `git cherry-pick 88bb50ee` (NE PAS faire `git merge`).
3. Résoudre proprement les conflits (`CHANGELOG.md`, `docs/CODEMAPS/app.md`) en gardant intégralement les entrées déjà sur `main` ET celles de `88bb50ee`, puis `git cherry-pick --continue`.
4. Vérifier `flutter pub get`, `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 erreur), et `flutter test test/unit/version_sync_test.dart` (100 % vert).
5. Ne pas pousser ni ouvrir de PR toi-même : écris `task_done.md` avec `{"status":"pass"}` et les sorties réelles d'analyze et du test.