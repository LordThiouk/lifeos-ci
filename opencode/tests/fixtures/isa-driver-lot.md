---
task: "Galass Driver — lot-client bugs & inscription (enfant)"
slug: 2026-11-22-galass-driver-lot-client
project: Galass_Driver
isa_kind: task
phase: build
progress: 26/27
isa_spec: 2.19.0
---

## Problem

Fixture de test extraite du snapshot Driver lot (g13, 2026-12-01). Sert à
valider la découpe par feature ; ce n'est pas l'ISA de production.

## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-20.1 | flutter-test | flutter test widget | étape bloquée ; message FR | flutter test test/presentation/auth/registration_photo_test.dart | literal |
| ISC-21 | flutter-test | flutter test (source image factice) + capture appareil | capture directe appelée ; image transmise | flutter test test/core/camera/profile_camera_test.dart | literal |
| ISC-21.1 | flutter-test | flutter test + capture appareil | capture directe appelée | flutter test test/core/camera/vehicle_docs_camera_test.dart | literal |
| ISC-21.2 | flutter-test | flutter test + capture appareil | capture directe appelée | flutter test test/core/camera/license_camera_test.dart | literal |
| ISC-21.3 | flutter-test | flutter test + logcat sans FATAL | message FR ; 0 exception | flutter test test/core/camera/camera_denied_test.dart | literal |
| ISC-21.4 | flutter-test | flutter test taille ≤ limite backend + PHPUnit upload | taille ≤ limite ; upload 200 | flutter test test/core/camera/capture_size_test.dart | literal |
| ISC-22 | device | captures émulateur + log, verdict en Decisions | écran identifié ; capture avant archivée par référence | emulateur Rider et Driver, scénario d'inscription | literal |
| ISC-22.1 | flutter-test | flutter test rouge puis vert + capture après | rouge sans correctif ; vert avec | flutter test test/presentation/auth/registration_refresh_test.dart | literal |
| ISC-23 | flutter-test | flutter test + capture appareil | demande « toujours » déclenchée après l'écran d'explication | flutter test test/presentation/permissions/always_location_flow_test.dart | literal |
| ISC-23.1 | flutter-test | flutter test | passage en ligne refusé ; bannière visible | flutter test test/presentation/permissions/always_location_denied_test.dart | literal |
| ISC-50 | device | captures émulateur + ligne Decisions | écran identifié pour les 2 apps | émulateur Rider et Driver, parcours login | literal |
| ISC-52 | flutter-test | flutter test widget + capture | numéro masqué ; lien → saisie prérempli | flutter test test/presentation/auth/otp_phone_display_test.dart | literal |
| ISC-53 | flutter-test | flutter test existants verts + grep des logs | 100 % pass ; 0 log du numéro brut | flutter test test/core/helper/phone_auth_helper_test.dart | literal |
| ISC-60 | bash | git grep + flutter analyze | 0 occurrence de `screens/Profile/` ; analyze sans erreur de résolution | git grep -n 'screens/Profile/' -- lib ; flutter analyze | literal |
| ISC-61 | ci | gradle.properties + conclusion du run CI | valeur ≤ 4g ; run success | gh run view <id> --json conclusion | literal |
| ISC-66 | flutter-test | flutter test : codes FirebaseAuthException | message FR pour chaque code courant | flutter test test/data/controller/firebase_phone_auth_errors_test.dart | literal |
| ISC-67 | flutter-test | flutter test widget : 320 dp, textScale 1.5 | 0 overflow | flutter test test/presentation/permissions/permission_banner_test.dart | literal |
| ISC-68 | flutter-test | flutter test unitaire | 14:05 et non 02:05 PM | flutter test test/core/helper/date_converter_test.dart | literal |
| ISC-69 | flutter-test | flutter test menu + git grep de la route | entrée absente ; route non référencée | flutter test test/presentation/profile/settings_menu_test.dart | literal |
| ISC-70 | bash | git grep Info.plist + test du canal | 0 description anglaise | rg -n 'NSLocation' ios/Runner/Info.plist | literal |
| ISC-80 | device | émulateur : `adb reboot` puis `adb install -r`, état en ligne via API | état hors ligne conservé 2 fois sur 2 | adb reboot ; adb install -r ; requête API statut chauffeur | literal |
| ISC-80.1 | flutter-test | flutter test ou ligne BUGS.md | test vert ou statut OBSOLÈTE | flutter test test/data/services/foreground_location_boot_test.dart | literal |
| ISC-81 | device | capture + logcat : temps restant à t0 vs `offer_timeout` | temps restant à t0 ≥ durée serveur − 3 s | e2e émulateur, offre de test, logcat horodaté | literal |
| ISC-81.1 | flutter-test | flutter test ou ligne BUGS.md | test vert ou statut OBSOLÈTE | flutter test test/presentation/dispatch/offer_countdown_test.dart | literal |
| ISC-82 | device | e2e : un dispatch → 1 surface, logcat | 1 surface d'acceptation | e2e émulateur, 1 dispatch, logcat | literal |
| ISC-82.1 | flutter-test | flutter test ou ligne BUGS.md | test vert ou statut OBSOLÈTE | flutter test test/presentation/dispatch/single_offer_surface_test.dart | literal |

## Features

### F0 · OTP / captures partagées

Why: aligner OTP Driver et E.164 avec Rider.

- [x] ISC-22: Reproduction avant correction : l'écran d'inscription qui ne se rafraîchit pas est identifié (app, écran) sur Driver, capture « avant » et log à l'appui. [app: Driver · classe: correctif dû · preuve: captures émulateur + log, verdict en Decisions]
- [x] ISC-22.1: Après correction, l'écran d'inscription identifié se met à jour sans relancer l'app (test rouge avant, vert après). [app: Driver (selon ISC-22) · classe: correctif dû · preuve: flutter test rouge puis vert + capture après] (after: ISC-22)
- [ ] ISC-50: Avant tout code : captures « avant » des écrans login/OTP du Rider et du Driver identifient l'écran exact ; si l'écran diffère de l'hypothèse de Decisions, Papa est consulté. [app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: lecture code + test] [scope:human — captures avant absentes, écran identifié sur capture actuelle]
- [x] ISC-52: Driver : même numéro masqué et même lien « Modifier » sur l'écran du code OTP. [app: Driver · classe: nouvelle fonctionnalité · preuve: flutter test widget + capture] (after: ISC-50)
- [x] ISC-53: Anti: la normalisation E.164 (`PhoneAuthHelper`, indicatif 221) reste identique et le numéro n'est pas écrit en clair dans les logs release. [app: Rider+Driver · classe: correctif dû · preuve: flutter test existants verts + grep des logs]

### F1 · Inscription photo / caméra / always-location

Why: points client 5–8 Driver.

- [x] ISC-20.1: L'écran d'inscription du Driver n'avance pas sans photo et affiche un message FR. [app: Driver · classe: nouvelle fonctionnalité · preuve: flutter test widget] (after: ISC-20)
- [x] ISC-21: La photo de profil se prend avec la caméra intégrée à l'app (capture directe, pas seulement la galerie). [app: Driver · classe: nouvelle fonctionnalité · preuve: flutter test (source image factice) + test automatique vert au SHA d'intégration ou run Artemis 46399940585]
- [x] ISC-21.1: Les documents du véhicule se capturent avec la caméra intégrée. [app: Driver · classe: nouvelle fonctionnalité · preuve: flutter test + test automatique vert au SHA d'intégration ou run Artemis 46399940585] (after: ISC-21)
- [x] ISC-21.2: Le permis de conduire se capture avec la caméra intégrée. [app: Driver · classe: nouvelle fonctionnalité · preuve: flutter test + test automatique vert au SHA d'intégration ou run Artemis 46399940585] (after: ISC-21)
- [x] ISC-21.3: Anti: permission caméra refusée → message FR et retour à l'écran sans crash. [app: Driver · classe: nouvelle fonctionnalité · preuve: flutter test + test automatique vert au SHA d'intégration ou run Artemis 46399940585] (after: ISC-21)
- [x] ISC-21.4: Les images capturées respectent le format et la taille acceptés par l'API d'envoi (pas de rejet 422 sur une photo caméra). [app: Driver+backend · classe: nouvelle fonctionnalité · preuve: flutter test taille ≤ limite backend + test automatique vert au SHA d'intégration ou run Artemis 46399940585] (after: ISC-21)
- [x] ISC-23: Le Driver demande la localisation « toujours » (arrière-plan Android, Always iOS) avec un écran d'explication FR, à l'inscription ou au premier passage en ligne. [app: Driver · classe: correctif dû · preuve: flutter test + capture appareil]
- [x] ISC-23.1: Anti: permission « toujours » refusée → le chauffeur ne passe pas en ligne et la bannière existante reste affichée (D-5 inchangé). [app: Driver · classe: correctif dû · preuve: flutter test] (after: ISC-23)

- ISC-10: RETIRÉ, décision Papa 27/11 — écrans permis/véhicule séparés comme main ; écran unique DriverKycScreen abandonné. [app: Driver · classe: retiré · preuve: décision Papa 27/11]
- ISC-10.1: RETIRÉ, décision Papa 27/11 — critère écran unique abandonné. [app: Driver · classe: retiré · preuve: décision Papa 27/11] (after: ISC-10)
- ISC-10.2: RETIRÉ avec ISC-10, décision Papa 27/11 — les écrans séparés redeviennent le flux post-auth. [app: Driver · classe: retiré · preuve: décision Papa 27/11] (after: ISC-10)
- - [ ] ISC-10.3: RETIRÉ, décision Papa 27/11 — plus de capture écran KYC unique. [app: Driver · classe: retiré · preuve: décision Papa 27/11] (after: ISC-10)

### F2 · CFG + bugs UI D-3…D-15

Why: builds CI et polish FR déjà entamés en W2.

- [x] ISC-60: CFG-1 (P1) : le Driver `main` importe `Profile/` alors que le dossier réel est `profile/` dans `route.dart:7` (correctif c9c65ff de la branche multistop). [app: Driver · classe: correctif dû · preuve: git grep + flutter analyze]
- [x] ISC-61: CFG-4 (P2) : `-Xmx` du Driver tient dans la mémoire du runner CI ; build CI vert (run lancé par Papa). [app: Driver · classe: correctif dû · preuve: gradle.properties + conclusion du run CI]
- [x] ISC-66: D-3 (P2) : les erreurs Firebase de connexion Driver sont affichées en FR par code d'erreur (plus de `e.message` brut anglais). [app: Driver · classe: correctif dû · preuve: flutter test : codes FirebaseAuthException]
- [x] ISC-67: D-6 (P2) : le bouton de la bannière de permission n'a plus de taille fixe 145×36 et ne déborde pas à 320 dp avec texte agrandi. [app: Driver · classe: correctif dû · preuve: flutter test widget : 320 dp, textScale 1.5]
- [x] ISC-68: D-12 (P2, tableau) : les heures s'affichent en 24 h dans `DateConverter`. [app: Driver · classe: correctif dû · preuve: flutter test unitaire]
- [x] ISC-69: D-13 (P2, tableau) : « Changer le mot de passe » n'est plus proposé dans les paramètres Driver (connexion par OTP seule). [app: Driver · classe: correctif dû · preuve: flutter test menu + git grep de la route]
- [x] ISC-70: D-15 (P2) : les descriptions `NSLocation*UsageDescription` et le canal de notification du service de premier plan sont en français. [app: Driver · classe: correctif dû · preuve: git grep Info.plist + test du canal]

### F3 · Dispatch / boot (D-1, D-9, D-12 run7)

Why: repro device puis fix ou BUGS.md OBSOLÈTE.

- [x] ISC-80: D-1 : après redémarrage de l'appareil ou mise à jour de l'app, un chauffeur hors ligne reste hors ligne ; test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert. [app: Driver+backend · classe: correctif dû · preuve: test automatique vert au SHA d'intégration ou run Artemis 46399940585]
- [x] ISC-80.1: D-1 : si REPRODUIT, correctif avec test rouge puis vert ; sinon ligne BUGS.md → OBSOLÈTE avec le log de non-reproduction. [app: Driver · classe: correctif dû · preuve: flutter test ou ligne BUGS.md] (after: ISC-80)
- [x] ISC-81: D-9 (run7) : le compte à rebours de l'offre démarre à la durée serveur (45 s / offer_timeout) à l'affichage ; test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert. [app: Driver+backend · classe: correctif dû · preuve: test automatique vert au SHA d'intégration ou run Artemis 46399940585]
- [x] ISC-81.1: D-9 (run7) : si REPRODUIT, correctif avec test rouge puis vert ; sinon BUGS.md → OBSOLÈTE avec preuve. [app: Driver · classe: correctif dû · preuve: flutter test ou ligne BUGS.md] (after: ISC-81)
- [x] ISC-82: D-12 (run7) : un dispatch ne présente qu'une seule surface d'acceptation, jamais deux (CallKit et modal), test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert. [app: Driver+backend · classe: correctif dû · preuve: test automatique vert au SHA d'intégration ou run Artemis 46399940585]
- [x] ISC-82.1: D-12 (run7) : si REPRODUIT, correctif avec test rouge puis vert ; sinon BUGS.md → OBSOLÈTE. [app: Driver · classe: correctif dû · preuve: flutter test ou ligne BUGS.md] (after: ISC-82)

## Anti-claims

- Anti: une case ISC-81/81.1/82/82.1/80 cochée sans preuve device ou ligne BUGS.md correspondante.
