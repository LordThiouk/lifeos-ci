# Correctif Galass_Rider : Autocomplete multi-pays (biais GPS + fallback Sénégal, fin du verrou `country:sn`)

## Contexte & décision produit (Papa, 21/12/2026)
Un client situé aux États-Unis ne voit aucun résultat lorsqu'il cherche une ville US pour commander une course, même après avoir ajouté les USA comme zone active dans l'admin backend.
Cause identifiée : `lib/data/repo/location/location_search_repo.dart` (`searchAddressByLocationName`) ajoute en dur `&components=country:${Environment.defaultCountryCode}` (`country:sn`) et ignore `position` (règle héritée d'ISC-62).

Nouvelle règle métier validée par Papa :
1. **Retirer le filtre strict `components=country:...`** dans `searchAddressByLocationName` (et vérifier s'il existe d'autres filtres pays durs sur la recherche d'adresse / sélection de lieu de course dans `Galass_Rider`).
2. **Utiliser un biais géographique non restrictif** (sans `strictbounds`) sur la position GPS de l'utilisateur :
   - Si `position != null` (coordonnées valides : `latitude` et `longitude` finis, et pas `(0.0, 0.0)`), ajouter le biais autour de la position GPS (`&location=${position.latitude},${position.longitude}&radius=50000`).
   - Si `position == null` (ou coordonnées `(0.0, 0.0)` / invalides), utiliser un **fallback sur Dakar / Sénégal** (réutiliser la constante Dakar de `Environment` si elle existe, sinon `14.7167,-17.4677`, `radius=50000`), toujours **sans** `components=country:sn` afin qu'une recherche d'adresse aux USA ou ailleurs reste possible.
3. **La validation de zone active reste côté backend** (ne pas re-filtrer par pays côté autocomplete).
4. Préserver le reste du contrat (URL Google Places Autocomplete, encodage propre si applicable sans casser les tests existants, signature de `searchAddressByLocationName`).

## Protocole TDD strict (OBLIGATOIRE — règle Papa 21/12/2026)
1. **Lire d'abord** `lib/data/repo/location/location_search_repo.dart`, `test/data/repo/location_search_repo_test.dart`, `lib/data/controller/location/select_location_controller.dart`, `lib/environment.dart`, `CHANGELOG.md`, et `docs/CODEMAPS/` (chercher quel fichier codemap documente `location_search_repo` / `ISC-62` / autocomplete).
2. **PHASE RED (avant toute modification de `lib/`)** :
   - Mettre à jour / ajouter les tests dans `test/data/repo/location_search_repo_test.dart` couvrant :
     - Absence totale de `components=country:` dans l'URL d'autocomplete (pour permettre les recherches USA et tout pays avec zone active).
     - Avec `position` aux USA (ex. New York `40.7128, -74.0060`) : l'URL contient `&location=40.7128,-74.006` (ou coordonnées exactes) et `&radius=50000`, sans `strictbounds` ni `components=country:`.
     - Avec `position == null` (fallback Sénégal) : l'URL contient le biais sur Dakar (`14.7167,-17.4677` ou constante `Environment`) et `&radius=50000`, sans `strictbounds` ni `components=country:`.
     - Avec `position` à `(0.0, 0.0)` : bascule proprement sur le fallback Dakar.
   - Lancer `flutter test test/data/repo/location_search_repo_test.dart` et **prouver que les nouveaux tests échouent (RED)** avant de modifier `lib/`.
3. **PHASE GREEN** :
   - Implémenter le correctif minimal et propre dans `lib/data/repo/location/location_search_repo.dart` (et mettre à jour le doc-commentaire qui mentionnait l'ancien verrou ISC-62).
   - Vérifier aussi les appelants (ex. `select_location_controller.dart`, `home_controller.dart`) pour s'assurer que `position` est bien transmise quand disponible et qu'aucun autre verrou `country:sn` ne bloque une adresse US dans le flux de recherche d'adresse course.
   - Relancer `flutter test test/data/repo/location_search_repo_test.dart` → **100 % GREEN**.

## Exigences PR hors ISA (OBLIGATOIRES — règle Papa 17/12/2026)
1. **`CHANGELOG.md`** : ajouter une ligne claire sous `[Unreleased]` (quoi, pourquoi, référence à cette PR / branche).
2. **`docs/CODEMAPS/<module>.md`** : mettre à jour le codemap concerné (ex. `docs/CODEMAPS/app.md` ou le module location) pour documenter la nouvelle règle métier (autocomplete sans verrou `country:sn`, biais GPS + fallback Dakar, validation de zone côté backend).
3. **Tests ciblés** verrouillant la règle dans `test/data/repo/location_search_repo_test.dart`.
4. **Ne laisser aucun fichier parasite** (pas de prompt, pas de rapport temporaire dans le dépôt).

## Vérification & livraison
- Lancer `flutter analyze` (0 erreur).
- Lancer `flutter test` complet (100 % vert).
- Commiter proprement sur la branche `fix/rider-autocomplete-gps-bias`, pousser vers `origin`, et ouvrir une Pull Request claire vers `main` avec le résumé RED → GREEN et les résultats exacts de `flutter analyze` et `flutter test`.