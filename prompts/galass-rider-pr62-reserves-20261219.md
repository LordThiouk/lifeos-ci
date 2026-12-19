# Corriger les 3 réserves de revue sur Galass Rider PR #62

Dépôt cible : `LordThiouk/Galass_Rider` (privé). Branche de travail : `fix/crashlytics-ota-rider-20261219` (PR brouillon #62 vers `main`, HEAD `a641b2765b865f5f95b559ce229884e7f2331a4d`).

## Contexte
La PR #62 corrige deux crashs Crashlytics de Rider 1.1.3 (113) : `Bad state: GoogleMapController ... was used after the associated GoogleMap widget had already been disposed` (`select_location_controller.dart`, `animateCamera`) et `Exception: Invalid image data` (préchargement de `assets/images/no_data.svg` via `AssetImage`). La revue a jugé la PR acceptable avec 3 réserves, à corriger ici. Le correctif doit rester **100 % Dart** (compatible patch OTA Shorebird).

## Réserve 1 — l'écran d'édition démonte encore sa carte pendant le premier chargement
Fichier : `lib/presentation/screens/location/screen/locationpicker/location_edit_screen.dart`, autour de la ligne 80 :
```dart
if (!isLoading && controller.isLoading == true && controller.isLoadingFirstTime == true)
  const SizedBox(width: double.infinity, height: double.infinity,)
else ...[
  ... GoogleMap( ... onMapCreated: (c) { controller.editMapController = c; ... } ...)
```
Quand cette condition devient vraie puis fausse, `GoogleMap` est démonté puis remonté : l'ancien `editMapController` est disposé alors que le contrôleur GetX le garde, et un appel caméra tardif peut planter.
À faire : garder `GoogleMap` monté pendant le premier chargement, comme dans `location_picker_screen.dart` (lignes ~228-235, où la condition `if (controller.isLoading && controller.isLoadingFirstTime)` a été remplacée par un `Stack` toujours monté). Si un indicateur de chargement est nécessaire, le superposer au-dessus de la carte (par ex. `Positioned.fill` dans le `Stack`) au lieu de remplacer la carte. Appeler `detachEditMapController()` dans `dispose()` est déjà fait : le conserver.

## Réserve 2 — `_animateCameraSafely` avale toutes les erreurs caméra
Fichier : `lib/data/controller/location/select_location_controller.dart`. La méthode actuelle ignore toute exception synchrone (`catch (_) {}`) et toute erreur asynchrone (`onError: (Object _, StackTrace __) {}`).
À faire : n'ignorer que l'erreur liée à un contrôleur disposé / widget démonté. Le plugin `google_maps_flutter` lève un `StateError` dont le message contient `was used after the associated GoogleMap widget had already been disposed` (voir `GoogleMapController._checkWidgetMountedOrThrow`). Vérifier le type et le message (par ex. `error is StateError && error.message.contains('disposed')`), côté synchrone ET côté `Future`. Toute autre erreur doit rester visible : la relancer ou la remonter (par ex. `Zone.current.handleUncaughtError`, `FlutterError.reportError`, ou `rethrow` dans un `catchError` filtré), sans faire planter silencieusement ni masquer des bugs réels. Garder les gardes existantes (`_mapControllersDisposed`, `controller == null`).

## Réserve 3 — le test ne détecte pas un appel sur un contrôleur disposé
Fichier : `test/data/controller/select_location_dispose_test.dart`. Le fake `_FakeGoogleMapController.animateCamera` lève `StateError` si `disposed` **avant** d'incrémenter `animateCalls`. Donc `expect(map.animateCalls, 0)` passe même si le contrôleur disposé a bien reçu l'appel (l'appel a lieu, l'exception est avalée, le compteur ne bouge pas).
À faire : durcir le fake et les tests pour qu'ils échouent réellement si un contrôleur disposé ou détaché reçoit encore `animateCamera` :
- compter **toutes** les tentatives d'appel, y compris celles sur un contrôleur disposé (incrémenter un compteur `animateAttempts` en tête de `animateCamera`, avant le `throw`) ;
- après `map.dispose()` (widget démonté avant `onClose`), puis après `detachMapControllers()` / `detachMapController()` / `detachEditMapController()` et après `onClose()`, appeler `animateMapCameraPosition()`, `animateMapCameraPosition(isFromEdit: true)`, `fitPolylineBounds(...)` et les autres méthodes caméra concernées, puis `await Future<void>.delayed(Duration.zero)` et vérifier `animateAttempts == 0` sur le fake disposé/détaché ;
- ajouter un test qui prouve que la réserve 2 est corrigée : un fake dont `animateCamera` renvoie une erreur **autre** que « disposed » (par ex. `Exception('camera boom')`) doit laisser cette erreur remonter (erreur non gérée observable dans le test), alors que l'erreur « disposed » reste ignorée ;
- si faisable sans dépendance lourde, ajouter un test widget qui vérifie que `EditLocationPickerScreen` garde `GoogleMap` dans l'arbre pendant le premier chargement ; sinon expliquer pourquoi dans le rapport.
Vérifier que le test durci échoue bien sur l'ancien comportement si c'est possible (par ex. en décrivant le raisonnement), sans casser les tests existants (ISC-64, ISC-83.1).

## Règles strictes
- Travaille uniquement sur `fix/crashlytics-ota-rider-20261219`. Ne modifie jamais `main`, aucun merge, ne pousse jamais toi-même (le workflow pousse).
- **100 % Dart** : aucune modification de `android/`, `ios/`, `pubspec.yaml`, `pubspec.lock` ni d'asset.
- Ne touche pas au correctif SVG (`lib/core/utils/util.dart`) sauf nécessité démontrée.
- Aucun secret en dur. Lance `gitleaks detect --no-git` (ou équivalent) avant de committer et donne la sortie brute.
- Si `flutter`/`dart` sont disponibles, lance `flutter analyze` et `flutter test test/data/controller/select_location_dispose_test.dart` (puis `flutter test`) et donne les sorties brutes. Sinon, dis-le clairement : ne prétends jamais qu'un test est passé.
- Aucun fichier inutile : pas de prompt, pas de compte rendu de run, pas de `task_done.md` dans le dépôt.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle` ; arrête-toi après deux recherches vides.
- Checkpoints : commit `wip: <étape>` après chaque réserve corrigée.
- N'invente aucun résultat : chaque constat cite fichier + ligne.
- Reste sous 28 minutes.

## Règle obligatoire de Papa (17/12/2026) pour un correctif hors ISA
1. Mettre à jour la ligne `CHANGELOG.md` de la PR #62 (ou en ajouter une) : quoi, pourquoi, PR #62 ;
2. Mettre à jour `docs/CODEMAPS/app.md` **si** une règle métier, un contrat API ou un flux change (sinon expliquer dans le rapport pourquoi ce n'est pas nécessaire) ;
3. Au moins un test ciblé qui verrouille chaque règle corrigée.

## Livrables
- Les 3 réserves corrigées, tests durcis, CHANGELOG (+ CODEMAPS si besoin) committés sur `fix/crashlytics-ota-rider-20261219`.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis pour chaque réserve : fichier:ligne, correctif appliqué (diff résumé), test qui la verrouille, sorties brutes de `flutter analyze` / `flutter test` (ou raison si non lancés), sortie gitleaks, verdict compatible OTA Shorebird OUI/NON, SHA des commits.
