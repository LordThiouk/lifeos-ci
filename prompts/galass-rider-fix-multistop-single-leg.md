# Tâche ciblée : aligner l'affichage des itinéraires multi-stop de `Galass_Rider` sur `Galass_Driver`

## Problème signalé
Sur `Galass_Rider`, pendant une course multi-stop, **tous les itinéraires (tous les tronçons) sont visibles en même temps** sur la carte.

## Comportement cible (celui de `Galass_Driver`, demandé par Papa)
1. **Un seul tronçon tracé à la fois** : pendant une course multi-stop, ne tracer que le tronçon actif — vers la cible active (le premier stop non terminé, puis vers la destination finale une fois tous les stops terminés). Ne PAS tracer les tronçons déjà terminés ni les tronçons suivants.
2. **Marqueurs des stops** : chaque stop valide garde son marqueur — la cible active a une icône/mise en avant dédiée, les autres stops (y compris les terminés) ont un badge gris numéroté.
3. **Recalcul sur `STOP_COMPLETED`** (et changements de statut/stops) : quand un stop est terminé, mettre à jour les stops, recalculer la cible active et les marqueurs, invalider le cache d'itinéraire si nécessaire, et recharger uniquement la polyligne du nouveau tronçon actif.
4. Pistes repérées précédemment dans `Galass_Rider` (à vérifier dans le code réel) : vérifier si le mode tronçon courant n'est activé que pour `RIDE_RUNNING` et pas `RIDE_ACTIVE`, et si `_routeCacheMatchesCurrentRoute` oublie de comparer `currentLegOriginLatLng` ou `navigateCurrentLegOnly`.

## Objectif strict (uniquement ce bug)
1. Identifier dans `Galass_Rider` le controller/service qui gère les polylines, marqueurs, cache de route et `STOP_COMPLETED` pendant une course multi-stop.
2. Implémenter l'alignement exact sur le comportement `Galass_Driver` ci-dessus avec un diff minimal et propre (ne pas toucher à l'ajout de stop en recherche ni à l'icône user en search driver).
3. **3 éléments obligatoires hors ISA** :
   - Ajouter une ligne dans `CHANGELOG.md` (quoi, pourquoi).
   - Mettre à jour le fichier `docs/CODEMAPS/<module>.md` concerné si le flux carte multi-stop y est documenté.
   - Ajouter au moins un test ciblé (Dart unit/widget test) qui vérifie qu'un seul tronçon actif est tracé, que le cache se rafraîchit quand la cible active change, et que `STOP_COMPLETED` bascule sur le tronçon suivant.
4. Commiter sur `fix/rider-multistop-single-leg` (`fix(multistop): render only active leg polyline and stop markers like Driver`) et pousser la branche.
5. Écrire `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}` avec les fichiers modifiés, la logique exacte et les tests ajoutés.