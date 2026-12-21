# Tâche — Correctif TDD strict (rouge → vert) : Version OTA dans Paramètres + audit/fix doublon d'icône en recherche chauffeur

## Problème 1 — Ligne Version invisible en OTA (`AppVersionLabel`)
Dans `lib/presentation/screens/profile_and_settings/widgets/app_version_label.dart` :
- `package_info_plus` a été ajouté après la release binaire `1.1.4+114`. En patch OTA Shorebird, `PackageInfo.fromPlatform()` lève `MissingPluginException`.
- Actuellement `loadPlatformAppVersion()` retourne `null` en cas d'erreur, et `AppVersionLabel` exige aussi `buildNumber.trim().isNotEmpty`, donc il rend `SizedBox.shrink()` et rien ne s'affiche dans Paramètres !

### Attendu (TDD rouge → vert)
1. **ROUGE d'abord** : ajouter des tests unitaires/widget dans `test/presentation/screens/profile_and_settings/app_version_label_test.dart` qui vérifient :
   - Quand `PackageInfo.fromPlatform()` échoue (ou retourne null), `loadPlatformAppVersion()` retombe sur `Environment.version` (ex. `1.1.4`) avec `buildNumber: ''`.
   - `AppVersionData.format(version: '1.1.4', buildNumber: '')` retourne `'Version 1.1.4'` (sans parenthèses vides `()`), et `AppVersionLabel` affiche bien ce texte au lieu de `SizedBox.shrink()`.
   - Quand `buildNumber` est renseigné (ex. `'114'`), le format reste `'Version 1.1.4 (114)'`.
2. **Fix minimal** dans `lib/presentation/screens/profile_and_settings/widgets/app_version_label.dart` :
   - Importer `Environment` (`lib/environment.dart`).
   - Dans `loadPlatformAppVersion()`, si `PackageInfo.fromPlatform()` lève une exception (ou renvoie une version vide), retourner `AppVersionData(version: Environment.version, buildNumber: '')` si `Environment.version.trim().isNotEmpty`.
   - Dans `AppVersionData.format(...)`, si `buildNumber.trim().isEmpty`, afficher `'${label.tr} $version'` (sinon `'${label.tr} $version ($buildNumber)'`).
   - Dans `AppVersionLabel.build`, ne plus exiger `data.buildNumber.trim().isNotEmpty` (seulement `data.version.trim().isNotEmpty`).

## Problème 2 — Doublon d'icône utilisateur toujours visible pendant la recherche chauffeur
Malgré la PR #66 (`shouldShowLiveUserMarkerForStatus` qui ne cache `user_marker_id` que pour `status == AppStatus.RIDE_PENDING`), Papa voit encore **2 icônes utilisateur** sur son iPhone pendant la recherche de chauffeur.

### Attendu (TDD rouge → vert)
1. Inspecter TOUS les fichiers de carte et de recherche chauffeur dans `lib/` (notamment `lib/data/controller/map/ride_map_controller.dart`, `lib/presentation/screens/ride_details/`, `lib/presentation/screens/location/`, `lib/presentation/screens/home/`, et tous les usages de `user_marker_id`, `pickup_marker_id`, `myLocationEnabled`, `RIDE_PENDING`, `search`, `finding`).
2. Identifier TOUTES les causes réelles du doublon :
   - Par exemple : `ride.status` qui vaut `null` / `''` / `'0'` avant ou pendant la recherche (`RIDE_PENDING`), ou `RideDetailsController` pas encore rempli quand `getMarkers` tourne, ou `pickupLatLng` très proche / identique à `mkUserLatLng`, ou un autre écran/contrôleur de carte qui affiche aussi un marqueur ou `myLocationEnabled: true` par-dessus le marqueur personnalisé.
3. **ROUGE d'abord** : ajouter au moins un test ciblé dans `test/unit/rider_search_driver_dup_icon_test.dart` qui reproduit le(s) cas réel(s) trouvé(s) AVANT le fix et prouver l'échec rouge.
4. **Fix propre et minimal** qui élimine le doublon sans casser le suivi de position une fois le chauffeur assigné/en course (`RIDE_ACTIVE` / `RIDE_RUNNING`), puis prouver le **VERT**.

## Vérifications obligatoires
- `flutter pub get`
- `flutter analyze --no-fatal-infos --no-fatal-warnings` → 0 erreur
- `flutter test` complet → **100 % VERT** (tous les tests doivent passer)
- Mettre à jour `CHANGELOG.md` et `docs/CODEMAPS/app.md`
- Commiter en local (ne pas pousser ni ouvrir de PR toi-même) et écrire `task_done.md` avec `{"status":"pass"}` et les preuves réelles rouge → vert.