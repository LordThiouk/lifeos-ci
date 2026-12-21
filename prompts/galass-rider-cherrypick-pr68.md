# Tâche — Rejouer linéairement la PR #68 sur `fix/rider-multistop-single-leg-v2`

## Contexte
La branche part du nouveau main (qui inclut #65, #66 et #71). On rejoue aussi fc696a22 (PR #70, carte à l'ajout d'un stop) puis les commits de la PR #68.
Les PR originales avaient uniquement un conflit sur `CHANGELOG.md` et `docs/CODEMAPS/app.md`. Le code de #68 a déjà passé la revue pré-merge (PASS) et `flutter-check` (456/457 verts).

## Objectif strict (historique linéaire, ZÉRO commit de merge)
1. `git fetch origin fix/rider-multistop-single-leg`
   git fetch origin fix/rider-add-stop-map-v2
2. Rejouer linéairement les commits suivants dans l'ordre avec `git cherry-pick` (NE PAS faire `git merge`) :
   `git cherry-pick fc696a225506013c999f5cf41e3ab1ea2e524d13 1d06d16a0a2e01c3cb424c72574015ab1db856d1 0660e5a49e94593d2add9ce4b14b08e3af154688 20529b8537a85f24f233683726a0dbf44a3cc2a5`
3. Pour chaque conflit éventuel (`CHANGELOG.md`, `docs/CODEMAPS/app.md`), garder intégralement les entrées déjà sur `main` ET celles du commit cherry-pické, puis `git cherry-pick --continue`.
4. Vérifier `flutter pub get`, `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 erreur), et `flutter test` complet (désormais 100 % vert puisque #71 `version_sync` est sur `main`).
5. Ne pas pousser ni ouvrir de PR toi-même : écris `task_done.md` avec `{"status":"pass"}` et les sorties réelles d'analyze et de `flutter test`.