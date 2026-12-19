# Diagnostic Crashlytics + correctif OTA Shorebird : Galass Rider

Dépôt cible : `LordThiouk/Galass_Rider`. Branche de travail : `fix/crashlytics-ota-rider-20261219` (créée depuis `main` @ `16e2fe5c74c98dac261a51381cbffbb132c4efb3`). Package Android `sn.galass.galassrider`, version en production **1.1.3 (113)**.

## Objectif
Diagnostiquer la cause racine exacte des deux crashs fatals ci-dessous relevés dans Firebase Crashlytics, vérifier si le correctif est 100 % Dart/Flutter (compatible patch OTA Shorebird sans changement natif), et préparer le correctif sur cette branche dédiée.

## Issue 1 — `c9b2fedf3c68089339359592c300be2a` (FATAL, répétitif : ~5 fois par utilisateur)
Titre : `package:galassrider/data/controller/location/select_location_controller.dart - SelectLocationController.animateMapCameraPosition`
Message : `io.flutter.plugins.firebase.crashlytics.FlutterError - Bad state: GoogleMapController for map ID 0 was used after the associated GoogleMap widget had already been disposed.`
Vue pour la première fois en 1.0.0, dernière fois en 1.1.3.

Événement du 19/12/2026 08:50:58 UTC (08:50 Dakar), Samsung SM-A136U, Android 13, 1.1.3 (113) :
```
io.flutter.plugins.firebase.crashlytics.FlutterError: Bad state: GoogleMapController for map ID 0 was used after the associated GoogleMap widget had already been disposed.
at GoogleMapController._checkWidgetMountedOrThrow (package:google_maps_flutter/src/controller.dart:441)
at GoogleMapController.animateCamera (package:google_maps_flutter/src/controller.dart:282)
at SelectLocationController.animateMapCameraPosition (package:galassrider/data/controller/location/select_location_controller.dart:410)
at SelectLocationController.getCurrentPosition (package:galassrider/data/controller/location/select_location_controller.dart:238)
at SelectLocationController.initialize (package:galassrider/data/controller/location/select_location_controller.dart:140)
```

Événement du 19/12/2026 00:14:22 UTC (00:14 Dakar), Samsung SM-A136U, Android 13, 1.1.3 (113), variante `550f7d891622f2a2eea44863d9700e1b` :
```
io.flutter.plugins.firebase.crashlytics.FlutterError: Bad state: GoogleMapController for map ID 0 was used after the associated GoogleMap widget had already been disposed.
at GoogleMapController._checkWidgetMountedOrThrow (package:google_maps_flutter/src/controller.dart:441)
at GoogleMapController.animateCamera (package:google_maps_flutter/src/controller.dart:282)
at SelectLocationController.animateMapCameraPosition (package:galassrider/data/controller/location/select_location_controller.dart:410)
at _LocationPickerScreenState.buildConfirmDestination.<fn>.<fn>.<fn>.<fn> (package:galassrider/presentation/screens/location/screen/locationpicker/location_picker_screen.dart:525)
```
Piste à vérifier (hypothèse, pas un fait) : appel asynchrone à `animateCamera` après la destruction de la GoogleMap (écran quitté, widget reconstruit), sans garde sur l'état monté / sans libérer le contrôleur dans `onClose`/`dispose`.

## Issue 2 — `1348f2946c6259c90ffeb3fdd76e9bcb` (FATAL)
Titre : `dart:ui - .instantiateImageCodecWithSize`
Message : `io.flutter.plugins.firebase.crashlytics.FlutterError - Exception: Invalid image data. Error thrown .`
Clés : `flutter_error_exception = Exception: Invalid image data`, `flutter_error_reason = thrown`.
Vue pour la première fois en 1.0.0, dernière fois en 1.1.3.

Événements du 19/12/2026 08:50:48 UTC et 00:13:33 UTC, et du 18/12/2026 22:48:54 UTC, Samsung SM-A136U, Android 13, 1.1.3 (113). Fil d'Ariane : `session_start` → `screen_view MainActivity` → `app_open MainActivity` (crash peu après l'ouverture).
```
io.flutter.plugins.firebase.crashlytics.FlutterError: Exception: Invalid image data. Error thrown .
at .instantiateImageCodecWithSize (dart:ui)
at PaintingBinding.instantiateImageCodecWithSize (package:flutter/src/painting/binding.dart:147)
at AssetBundleImageProvider._loadAsync (package:flutter/src/painting/image_provider.dart:788)
at MultiFrameImageStreamCompleter._handleCodecReady (package:flutter/src/painting/image_stream.dart:1021)
```
La pile ne contient **aucune frame applicative** : l'image vient d'un asset du bundle (`AssetBundleImageProvider`, donc `Image.asset`/`AssetImage`/`ExactAssetImage`, pas une image réseau ni un fichier). À faire : trouver quel(s) asset(s) image de `pubspec.yaml`/`assets/` sont invalides, vides, tronqués, ou d'un format non décodable (ex. fichier SVG/JSON renommé, LFS non résolu, fichier HTML d'erreur), en vérifiant les octets magiques réels de chaque image du dépôt ; vérifier aussi les images chargées au démarrage. Ne remplace pas un asset si ce n'est pas prouvé. Si la correction exige de remplacer/ajouter un asset, indique si cela reste compatible avec un patch Shorebird.

## À faire
1. `git rev-parse HEAD` et `git log -3 --oneline`.
2. Lire les fichiers cités (`select_location_controller.dart` lignes ~140, ~238, ~410 ; `location_picker_screen.dart` ~525) et établir la cause racine de l'issue 1.
3. Pour l'issue 2, inventorier les assets image et vérifier leur validité (ex. `file`, en-têtes PNG/JPEG/WebP/GIF).
4. Appliquer le correctif minimal 100 % Dart si possible, ajouter les tests ciblés, CHANGELOG, CODEMAPS si besoin, committer.

## Règles strictes
- Travaille uniquement sur la branche `fix/crashlytics-ota-rider-20261219` de `LordThiouk/Galass_Rider`. Ne modifie jamais `main`/`master`, ne fais aucun merge, ne pousse jamais toi-même (le workflow pousse).
- Objectif Shorebird OTA : correctif **100 % Dart/Flutter**. Aucune modification native (`android/`, `ios/`, `pubspec` avec plugin natif, assets natifs) si évitable. Si un changement natif ou d'asset est indispensable, dis-le clairement et explique pourquoi (le patch OTA serait alors impossible).
- Aucun secret en dur. Si gitleaks est disponible, lance `gitleaks detect --no-git` (ou équivalent) avant de committer.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor` (ex. `rg --glob '!node_modules' --glob '!build'`). Arrête-toi après deux recherches vides.
- Checkpoints : commit `wip: <étape>` après chaque sous-étape terminée (diagnostic, correctif, tests).
- N'invente aucun résultat : chaque constat cite fichier + ligne ; chaque test lancé donne sa sortie brute. Si une commande n'a pas pu être lancée, dis-le avec la raison.
- Reste sous 28 minutes.

## Règle obligatoire de Papa (17/12/2026) pour un correctif hors ISA
Si tu prépares un correctif sur la branche, la branche doit contenir :
1. Une ligne dans `CHANGELOG.md` (quoi, pourquoi, branche `fix/crashlytics-ota-rider-20261219` ; « PR à venir » si aucune PR n'existe) ;
2. La mise à jour de `docs/CODEMAPS/<module>.md` concerné **si** une règle métier, un contrat API ou un flux change (sinon écris dans le rapport pourquoi ce n'est pas nécessaire) ;
3. Au moins un test ciblé qui verrouille la règle corrigée.
Ne commite **pas** de fichier de prompt, de compte rendu de run ni `task_done.md` dans le dépôt.

## Livrables
- Correctif + tests + CHANGELOG (+ CODEMAPS si besoin) committés sur `fix/crashlytics-ota-rider-20261219`.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis pour chaque issue : cause racine exacte (fichier:ligne), correctif proposé/appliqué (diff résumé), verdict **compatible patch OTA Shorebird : OUI/NON** avec justification, résultats bruts des tests (`flutter analyze`, `flutter test <test ciblé>`), et SHA des commits.
