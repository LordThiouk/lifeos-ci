# Tâche — Rejouer linéairement le commit de la PR #67 (`24e1d4c5`) sur `fix/rider-add-stop-map-v2`

## Contexte
La branche `fix/rider-add-stop-map-v2` part de `main` (qui inclut #65 et #66). La PR #67 (`24e1d4c5`, carte absente à l'ajout d'un stop) avait uniquement un conflit sur `CHANGELOG.md` et `docs/CODEMAPS/app.md`.

## Objectif strict (historique linéaire, ZÉRO commit de merge)
1. `git fetch origin fix/rider-add-stop-map`
2. `git cherry-pick 24e1d4c5` (NE PAS faire `git merge`).
3. Résoudre proprement les conflits (`CHANGELOG.md`, `docs/CODEMAPS/app.md`) en gardant intégralement les entrées déjà sur `main` ET celles de `24e1d4c5`, puis `git cherry-pick --continue`.
4. Vérifier `flutter pub get`, `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 erreur), et `flutter test test/unit/multistop_add_stop_map_test.dart` (100 % vert).
5. Ne pas pousser ni ouvrir de PR toi-même : écris `task_done.md` avec `{"status":"pass"}` et les sorties réelles d'analyze et du test.