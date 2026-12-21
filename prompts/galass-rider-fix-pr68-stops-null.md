# Tâche — Corriger le point bloquant de revue sur `PR #68` (`stops: null` Pusher) en TDD rouge → vert

## Contexte (point bloquant `VERDICT: BLOCK` de la revue pré-merge)
Dans `lib/data/controller/map/ride_map_controller.dart` (autour des lignes 719–732), `syncCurrentLegFromStops` réécrit toujours `intermediateStopLatLngs` à partir de `stops ?? const []`.
Or les mises à jour Pusher n'envoient pas la liste des `stops` (`updateRide` passe `stops: null`). Sur une course multi-stop en cours (`RIDE_RUNNING`), la moindre mise à jour Pusher vide alors `intermediateStopLatLngs`, désactive le mode tronçon actif et recharge l'itinéraire complet sans waypoints ni marqueurs d'arrêts.

## Objectif strict (TDD rouge → vert)
1. Exécuter `flutter pub get`.
2. **ROUGE d'abord** : ajouter un test de régression ciblé (dans `test/unit/multistop_map_test.dart` ou `test/unit/multistop_progression_test.dart`) qui simule une course multi-stop en `RIDE_RUNNING` avec des arrêts déjà chargés, puis un appel `updateRide` / `syncCurrentLegFromStops` avec `stops: null` (payload Pusher), et vérifie que :
   - `intermediateStopLatLngs` est conservé (non vidé),
   - le tronçon actif et les marqueurs d'arrêts restent en place.
   Exécuter `flutter test <ce_fichier_test>` AVANT le fix et consigner la preuve **ROUGE** exacte.
3. **Fix minimal et propre** dans `lib/data/controller/map/ride_map_controller.dart` :
   - Ne reconstruire `intermediateStopLatLngs` que lorsque `stops != null`.
   - Quand `stops == null`, conserver les arrêts déjà connus et le tronçon actif en cours (tout en gérant proprement le cas où la course n'est plus multi-stop ou est terminée).
   - Profiter du passage si trivial et sans risque pour utiliser `validStops.isNotEmpty` au lieu de `list.isNotEmpty` pour `useCurrentLeg`.
4. **VERT ensuite** :
   - `flutter analyze --no-fatal-infos --no-fatal-warnings` → 0 erreur
   - `flutter test test/data/controller/ride_map_route_cache_test.dart test/unit/multistop_map_test.dart test/unit/multistop_progression_test.dart` → **100 % VERT**
   - `flutter test` complet → aucun échec hors `version_sync_test.dart` (préexistant sur `main` avant merge de la PR #69).
5. Mettre à jour `CHANGELOG.md` et `docs/CODEMAPS/app.md` si la règle de conservation des stops sur payload Pusher `stops: null` doit y figurer.
6. Ne pas pousser ni ouvrir de PR toi-même : committe en local et écris `task_done.md` avec `{"status":"pass"}` et les preuves réelles rouge → vert.