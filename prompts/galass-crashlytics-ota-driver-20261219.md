# Diagnostic Crashlytics + correctif OTA Shorebird : Galass Driver

Dépôt cible : `LordThiouk/Galass_Driver`. Branche de travail : `fix/crashlytics-ota-driver-20261219` (créée depuis `main` @ `370d1236c233c84a47b0353e5769463dc3ad90f2`). Package Android `sn.galass.galassdriver`, version en production **1.2.3 (64)**.

## Objectif
Diagnostiquer la cause racine exacte du crash fatal ci-dessous relevé dans Firebase Crashlytics, vérifier si le correctif est 100 % Dart/Flutter (compatible patch OTA Shorebird sans changement natif), et préparer le correctif sur cette branche dédiée.

## Issue — `1348f2946c6259c90ffeb3fdd76e9bcb` (FATAL, répétitif : ~6 fois par utilisateur)
Titre : `dart:ui - .instantiateImageCodecWithSize`
Message : `io.flutter.plugins.firebase.crashlytics.FlutterError - Exception: Invalid image data. Error thrown .`
Clés : `flutter_error_exception = Exception: Invalid image data`, `flutter_error_reason = thrown`.
Vue pour la première fois en 1.0.0, dernière fois en 1.2.3.

Événement du 19/12/2026 08:51:19 UTC (08:51 Dakar), Samsung SM-A136U, Android 13, 1.2.3 (64), variante `e49b400684ef7e349078476be70b5313` :
```
io.flutter.plugins.firebase.crashlytics.FlutterError: Exception: Invalid image data. Error thrown .
at .instantiateImageCodecWithSize (dart:ui)
at PaintingBinding.instantiateImageCodecWithSize (package:flutter/src/painting/binding.dart:147)
at AssetBundleImageProvider._loadAsync (package:flutter/src/painting/image_provider.dart:788)
at MultiFrameImageStreamCompleter._handleCodecReady (package:flutter/src/painting/image_stream.dart:1021)
```
Même pile sur un Xiaomi 24094RAD4G, Android 16, 1.2.3 (64), le 18/12/2026 22:36:07 UTC.

Variante plus ancienne `707fae988ed2ea2b3a4b7b2af94c8903`, 16/11/2026 18:58:21 UTC, Samsung SM-A032F, Android 13, version **1.1.1 (60)** ; log : `Instance of 'ErrorDescription'` :
```
io.flutter.plugins.firebase.crashlytics.FlutterError: Exception: Invalid image data. Error thrown .
at .instantiateImageCodecWithSize (dart:ui)
at PaintingBinding.instantiateImageCodecWithSize (package:flutter/src/painting/binding.dart:147)
at FileImage._loadAsync (package:flutter/src/painting/image_provider.dart:1639)
at MultiFrameImageStreamCompleter._handleCodecReady (package:flutter/src/painting/image_stream.dart:1021)
```
La pile actuelle (1.2.3) ne contient **aucune frame applicative** : l'image vient d'un asset du bundle (`AssetBundleImageProvider`, donc `Image.asset`/`AssetImage`/`ExactAssetImage`). La variante ancienne venait d'un fichier local (`FileImage`). À faire : trouver quel(s) asset(s) image de `pubspec.yaml`/`assets/` sont invalides, vides, tronqués ou d'un format non décodable (fichier SVG/JSON renommé, LFS non résolu, page HTML d'erreur), en vérifiant les octets magiques réels de chaque image ; repérer aussi les usages de `FileImage`/`Image.file` sans `errorBuilder` ni vérification que le fichier est une image valide. Ne remplace pas un asset si ce n'est pas prouvé. Si la correction exige de remplacer/ajouter un asset, indique si cela reste compatible avec un patch Shorebird.

## À faire
1. `git rev-parse HEAD` et `git log -3 --oneline`.
2. Inventorier les assets image et vérifier leur validité (ex. `file`, en-têtes PNG/JPEG/WebP/GIF) ; chercher les chargements d'images au démarrage et les `FileImage`/`Image.file`.
3. Appliquer le correctif minimal 100 % Dart si possible (ex. `errorBuilder` / image de repli, garde sur les données), ajouter les tests ciblés, CHANGELOG, CODEMAPS si besoin, committer.

## Règles strictes
- Travaille uniquement sur la branche `fix/crashlytics-ota-driver-20261219` de `LordThiouk/Galass_Driver`. Ne modifie jamais `main`/`master`, ne fais aucun merge, ne pousse jamais toi-même (le workflow pousse).
- Objectif Shorebird OTA : correctif **100 % Dart/Flutter**. Aucune modification native (`android/`, `ios/`, `pubspec` avec plugin natif, assets natifs) si évitable. Si un changement natif ou d'asset est indispensable, dis-le clairement et explique pourquoi (le patch OTA serait alors impossible).
- Aucun secret en dur. Si gitleaks est disponible, lance `gitleaks detect --no-git` (ou équivalent) avant de committer.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor` (ex. `rg --glob '!node_modules' --glob '!build'`). Arrête-toi après deux recherches vides.
- Checkpoints : commit `wip: <étape>` après chaque sous-étape terminée (diagnostic, correctif, tests).
- N'invente aucun résultat : chaque constat cite fichier + ligne ; chaque test lancé donne sa sortie brute. Si une commande n'a pas pu être lancée, dis-le avec la raison.
- Reste sous 28 minutes.

## Règle obligatoire de Papa (17/12/2026) pour un correctif hors ISA
Si tu prépares un correctif sur la branche, la branche doit contenir :
1. Une ligne dans `CHANGELOG.md` (quoi, pourquoi, branche `fix/crashlytics-ota-driver-20261219` ; « PR à venir » si aucune PR n'existe) ;
2. La mise à jour de `docs/CODEMAPS/<module>.md` concerné **si** une règle métier, un contrat API ou un flux change (sinon écris dans le rapport pourquoi ce n'est pas nécessaire) ;
3. Au moins un test ciblé qui verrouille la règle corrigée.
Ne commite **pas** de fichier de prompt, de compte rendu de run ni `task_done.md` dans le dépôt.

## Livrables
- Correctif + tests + CHANGELOG (+ CODEMAPS si besoin) committés sur `fix/crashlytics-ota-driver-20261219`.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis pour chaque issue : cause racine exacte (fichier:ligne), correctif proposé/appliqué (diff résumé), verdict **compatible patch OTA Shorebird : OUI/NON** avec justification, résultats bruts des tests (`flutter analyze`, `flutter test <test ciblé>`), et SHA des commits.
