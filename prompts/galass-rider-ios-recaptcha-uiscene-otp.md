# Correctif iOS Firebase Phone Auth (reCAPTCHA UIScene + codes d'erreur + Crashlytics) — Galass_Rider

Petit correctif hors ISA. Porte sur Galass_Rider le même correctif que celui demandé sur Galass_Driver (`fix/ios-recaptcha-uiscene-otp`). Ne crée pas d'ISA. Va droit au but dans le périmètre ci-dessous.

## Contexte
Quand la vérification silencieuse APNs échoue sur iOS, Firebase Phone Auth bascule sur le reCAPTCHA Safari (`galass.firebaseapp.com`). Au retour, l'erreur peut remonter dans `verificationFailed`.
Rider a le même socle iOS que Driver : `UIApplicationSceneManifest` (`UIScene`) avec `FlutterSceneDelegate` et `FlutterImplicitEngineDelegate` dans `ios/Runner/AppDelegate.swift`, sans `SceneDelegate.swift` qui relaie les callbacks URL (`openURLContexts`) à `Auth.auth().canHandle(url)`.

## Objectifs obligatoires
1. **Relais URL UIScene pour Firebase Phone Auth sur iOS**
   - Ajouter `ios/Runner/SceneDelegate.swift`, sous-classe de `FlutterSceneDelegate`, qui relaie chaque URL de `scene(_:openURLContexts:)` à `Auth.auth().canHandle(url)` (import `FirebaseAuth`) puis appelle `super.scene(scene, openURLContexts: URLContexts)`.
   - L'enregistrer dans `ios/Runner.xcodeproj/project.pbxproj` (PBXBuildFile, PBXFileReference, groupe Runner, phase Sources de la cible Runner) et pointer `UISceneDelegateClassName` dans `ios/Runner/Info.plist` vers `$(PRODUCT_MODULE_NAME).SceneDelegate`.
   - Vérifier aussi `application(_:open:options:)` dans `AppDelegate.swift` si nécessaire, sans casser `FlutterImplicitEngineDelegate` ni les plugins Flutter (Google Maps, Google Sign-In, APNs, etc.).
   - Aucune référence cassée dans `project.pbxproj`. Ne pas modifier les clés, entitlements ni `CFBundleURLSchemes` existants.

2. **Messages d'erreur Firebase Phone Auth**
   - Aujourd'hui `lib/data/controller/auth/login_controller.dart`, `lib/data/controller/auth/auth/registration_controller.dart` et `lib/data/controller/auth/auth/sms_verification_controller.dart` affichent le `e.message` brut de Firebase.
   - Ajouter un helper `lib/core/helper/firebase_auth_error_messages.dart` et l'utiliser sur ces quatre points d'appel pour ne plus afficher `e.message` brut ni le numéro de téléphone.
   - Utiliser le mécanisme de traduction déjà en place dans Rider (français et anglais au minimum) ; messages simples, compréhensibles par un passager.
   - Codes iOS reCAPTCHA / APNs / client à mapper : `missing-client-identifier`, `web-internal-error`, `web-network-request-failed`, `app-verification-user-interaction-failure`, `keychain-error`, `invalid-client-id`, `unauthorized-domain`, `billing-not-enabled`, `sms-not-sent`, `region-not-enabled`.
   - Mapper aussi les codes courants pour ne pas dégrader l'existant : `invalid-phone-number`, `missing-phone-number`, `invalid-verification-code`, `invalid-verification-id`, `missing-verification-code`, `session-expired`, `code-expired`, `too-many-requests`, `quota-exceeded`, `network-request-failed`, `app-not-authorized`, `missing-app-credential`, `invalid-app-credential`, `operation-not-allowed`, `user-disabled`, `user-not-found`, `credential-already-in-use`, `account-exists-with-different-credential`, `captcha-check-failed`, `web-context-cancelled`, `web-context-already-presented`, `timeout`, `internal-error`.
   - Code inconnu : message générique traduit.

3. **Diagnostic Crashlytics non-fatal sans PII**
   - Dans `lib/services/AuthService.dart`, réutiliser `_recordPhoneAuthFailure` (déjà présent pour `verificationFailed`), sans le doubler.
   - L'étendre aux `FirebaseAuthException` de `verificationCompleted` (signIn automatique) et de la vérification de l'OTP.
   - Enregistrer l'étape (`sendOtp` / `verifyOtp` / `signIn`) en plus du code `e.code`. Pour les nouveaux appels, ne transmettre ni numéro de téléphone ni `e.message`.
   - Garder le `timeout` de 120 s existant et le comportement fonctionnel de ces méthodes.

4. **TDD strict (obligatoire)**
   - Écrire d'abord des tests ciblés : câblage iOS (`Info.plist`, `SceneDelegate.swift`, `project.pbxproj`), mapping des codes d'erreur, Crashlytics. Prouver le ROUGE avant le correctif.
   - Appliquer les correctifs puis prouver le VERT avec `flutter test` réellement exécuté sur ces tests et sur les tests d'authentification existants (`test/services/auth_service_test.dart`, `test/core/helper/phone_auth_helper_test.dart`, `test/integration/auth_flow_test.dart`, `test/presentation/auth/`, `test/presentation/screens/auth/`).
   - Tous les tests exécutés doivent passer. Faire `flutter analyze` sur les fichiers Dart modifiés.

5. **Éléments obligatoires hors ISA**
   - Une ligne dans `CHANGELOG.md` (quoi et pourquoi).
   - Mettre à jour `docs/CODEMAPS/ios.md` et `docs/CODEMAPS/auth.md`.

6. **Garde-fous**
   - Périmètre limité aux fichiers ci-dessus. Ne pas toucher aux dépendances, à Android, à la version de l'app ni aux ISA.
   - Exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods` de toute recherche `rg`, `grep` ou `find`. Arrêter après deux passes vides.
   - Faire un commit local `wip: <étape>` après chaque sous-étape terminée.
   - Ne pas ajouter d'autres fichiers, prompts ou comptes rendus dans le dépôt. Aucun secret ni numéro de téléphone réel.
   - Le workflow pousse sur `fix/ios-recaptcha-uiscene-otp` et ouvre la PR brouillon. Dans ton rapport final, donner le détail TDD (rouge puis vert), les fichiers modifiés et les commandes de test exécutées.
