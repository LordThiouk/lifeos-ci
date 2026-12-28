# Correctif iOS Firebase Phone Auth (reCAPTCHA UIScene + codes d'erreur + Crashlytics) — Galass_Driver

## Contexte
Un client iOS (`Galass Driver 1.2.4 (66)`) tombe sur le fallback reCAPTCHA Safari (`galass.firebaseapp.com` — « Verifying you're not a robot... ») puis échoue immédiatement dans `verificationFailed` avec le message générique `La connexion a échoué. Réessaie.` (cas `default:` de `lib/core/helper/firebase_auth_error_messages.dart`), sans rien remonter dans Crashlytics.

L'app utilise `UIApplicationSceneManifest` (`UIScene`) avec `FlutterImplicitEngineDelegate` dans `ios/Runner/AppDelegate.swift`, sans `SceneDelegate.swift` qui relaie les callbacks URL (`openURLContexts`) à `Auth.auth().canHandle(url)`.

## Objectifs obligatoires
1. **Relais URL UIScene pour Firebase Phone Auth sur iOS** :
   - Inspecter `ios/Runner/Info.plist`, `ios/Runner/AppDelegate.swift` et `ios/Runner.xcodeproj/project.pbxproj`.
   - Vérifier comment `UIApplicationSceneManifest` (`UISceneDelegateClassName`) est configuré (ex. `FlutterSceneDelegate` vs `$(PRODUCT_MODULE_NAME).SceneDelegate`).
   - Ajouter un `ios/Runner/SceneDelegate.swift` (héritant de `FlutterSceneDelegate`) enregistré dans `project.pbxproj` et `Info.plist` qui relaie `scene(_:openURLContexts:)` à `Auth.auth().canHandle(url)` (import `FirebaseAuth`) avant `super.scene(scene, openURLContexts: URLContexts)`, et aussi `application(_:open:options:)` si nécessaire, sans casser `FlutterImplicitEngineDelegate` ni les plugins Flutter (Google Sign-In, APNs, etc.).
   - Vérifier la syntaxe Swift et l'intégrité de `project.pbxproj` (aucune référence cassée).

2. **Mapping complet des codes d'erreur Firebase Phone Auth iOS (reCAPTCHA / APNs / client)** :
   - Dans `lib/core/helper/firebase_auth_error_messages.dart`, mapper proprement en français les codes iOS qui tombaient dans `default:` :
     - `missing-client-identifier`
     - `web-internal-error`
     - `web-network-request-failed`
     - `app-verification-user-interaction-failure`
     - `keychain-error`
     - `invalid-client-id`
     - `unauthorized-domain`
     - `billing-not-enabled`
     - `sms-not-sent`
     - `region-not-enabled`
   - Ne jamais exposer `e.message` brut ni le numéro de téléphone (respecter ISC-53 / D-3).

3. **Diagnostic Crashlytics non-fatal sans PII** :
   - Dans `lib/data/controller/auth/firebase_phone_auth_controller.dart`, lors d'un `verificationFailed` (et des `FirebaseAuthException` dans `_signInWithCredential` / `verifyOtp`), enregistrer une erreur non-fatale dans Crashlytics (si `firebase_crashlytics` est déjà dans `pubspec.yaml`, en mode safe/testable via injection ou guard pour ne pas casser les tests unitaires) contenant **uniquement** le code `e.code` et l'étape (`sendOtp` / `verifyOtp` / `signIn`), **jamais** le numéro de téléphone ni `e.message`.

4. **TDD strict (obligatoire)** :
   - Écrire d'abord les tests unitaires dans `test/data/controller/firebase_phone_auth_errors_test.dart` (et/ou un nouveau test ciblé pour le contrôleur et la vérification de `Info.plist` / `SceneDelegate.swift`) et **prouver le test ROUGE** (échec avant correctif).
   - Appliquer les correctifs, puis **prouver le test VERT** en exécutant réellement `flutter test` sur les tests ciblés ET la suite pertinente. Tous les tests doivent passer.

5. **Éléments obligatoires hors-ISA** :
   - Ajouter une ligne dans `CHANGELOG.md` (quoi, pourquoi, référence PR).
   - Mettre à jour le fichier `docs/CODEMAPS/<module>.md` concerné s'il existe dans le dépôt (sinon le signaler dans le corps de la PR).

6. **Livraison** :
   - Pousser sur la branche `fix/ios-recaptcha-uiscene-otp` (jamais `main`).
   - Ouvrir une **PR en brouillon** vers `main` avec le détail TDD (rouge → vert), les fichiers modifiés et les commandes de test exécutées.
   - Ne PAS fusionner la PR.