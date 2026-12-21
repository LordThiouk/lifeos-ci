# Tâche — Corriger la régression `ISC-63` sur `PR #68` (`fix/rider-multistop-single-leg`) en TDD rouge → vert

## Contexte
La branche `Galass_Rider@fix/rider-multistop-single-leg` (PR #68) a introduit une régression prouvée sur `galass-ci` :
`❌ test/data/controller/ride_map_route_cache_test.dart: ISC-63 five identical refreshes trigger a single Directions call (failed)`

## Objectif strict (TDD rouge → vert)
1. Exécuter `flutter pub get`, puis `flutter test test/data/controller/ride_map_route_cache_test.dart` AVANT toute modification et consigner la preuve **ROUGE** exacte.
2. Analyser la cause racine dans `lib/data/controller/map/ride_map_controller.dart` et `lib/data/controller/ride/ride_details/ride_details_controller.dart` (sans casser le comportement multi-stop aligné sur Driver : 1 seul tronçon actif + marqueurs de stops + recalcul sur `STOP_COMPLETED`).
3. Appliquer le correctif propre sur la clé/correspondance du cache Directions pour que 5 rafraîchissements identiques ne déclenchent qu'un seul appel Directions (`ISC-63`) tout en recalculant dès que le tronçon actif change.
4. Exécuter et consigner les preuves **VERT** :
   - `flutter analyze --no-fatal-infos --no-fatal-warnings` → 0 erreur
   - `flutter test test/data/controller/ride_map_route_cache_test.dart test/unit/multistop_map_test.dart test/unit/multistop_progression_test.dart` → **100 % VERT**
   - `flutter test` complet → aucun échec hors `version_sync_test.dart` (préexistant sur `main` et corrigé dans une PR séparée).
5. Mettre à jour `CHANGELOG.md` et `docs/CODEMAPS/app.md` si la règle du cache a été précisée.
6. Ne pas pousser ni ouvrir de PR toi-même : committe en local et écris `task_done.md` avec `{"status":"pass"}` et les preuves réelles rouge → vert.