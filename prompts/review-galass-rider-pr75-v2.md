# Revue de code pré-merge (2e passe) — Galass_Rider PR #75

Tu es le relecteur de code indépendant (code-review + sécurité + qualité) avant fusion de la PR : https://github.com/LordThiouk/Galass_Rider/pull/75
- Branche de la PR : `fix/ios-recaptcha-uiscene-otp`, head `5f81d9ba3849fb9d32ca25bad2009a87abe85636`.
- Base : `main`, `4f6377ab55e20c7726d509d733aebbe82f9674ca`.
- Tu travailles sur la branche de revue séparée `verify/rider-pr75-review-2`, créée depuis ce même head.
- Run d'origine : LordThiouk/lifeos-ci run 52385507387.
- Même type de correctif que Galass_Driver PR #35.

## Lecture seule — priorité sur le préambule
**NE MODIFIE AUCUN FICHIER DU DÉPÔT. NE FAIS AUCUN COMMIT NI PUSH, AUCUN MERGE.** Ces consignes remplacent les consignes générales du préambule qui demandent de committer ou de corriger. N'écris pas de commentaire sur la PR. Si un test échoue, signale-le sans le corriger.
Pour tous les tests, n'écris les fichiers temporaires et journaux que dans `/tmp` (par exemple `/tmp/review-notes.md` pour tes notes intermédiaires).
Avant de terminer, vérifie `git status --porcelain` : si les outils Flutter ont modifié ou créé des fichiers incidemment, restaure uniquement ces changements locaux dans la copie de travail (le workflow sauvegarde automatiquement toute modification laissée dans le dépôt). Reste sur la branche de revue ; pour tester l'état avant correctif, utilise un dossier séparé sous `/tmp`.
Interdits : secrets, accès au VPS, SSH, push, merge, force-push. N'affiche jamais de secret.

## Points à vérifier
Vérifie d'abord `git rev-parse HEAD` et signale tout écart avec le head attendu.
Lis en entier `git diff 4f6377ab55e20c7726d509d733aebbe82f9674ca...5f81d9ba3849fb9d32ca25bad2009a87abe85636`, avec `git diff --stat` et `git log --oneline 4f6377ab55e20c7726d509d733aebbe82f9674ca..5f81d9ba3849fb9d32ca25bad2009a87abe85636`.

1. **Conformité au prompt d'origine** (reproduit intégralement à la fin, source : `prompts/galass-rider-ios-recaptcha-uiscene-otp.md` sur `fullrun-prompts` de LordThiouk/lifeos-ci). Vérifie chaque exigence ; les instructions de lecture seule ci-dessus priment sur ses consignes d'implémentation et de commit.
   - Relais iOS : `SceneDelegate` relaie les URL Firebase Auth, enregistrement dans `project.pbxproj` et `Info.plist`, compatibilité avec Flutter et les plugins.
   - Messages d'erreur traduits (français et anglais) remplaçant le `e.message` brut dans la connexion, l'inscription et la vérification SMS ; couverture des codes et message générique.
   - Diagnostics Crashlytics : réutilisation du helper existant, étapes enregistrées, absence de données personnelles.
   - Délai de 120 s conservé.
   - Bugs, régressions, sécurité et périmètre.
2. **TDD strict** : les tests ont-ils été écrits avant le correctif ? Reproduis le **rouge avant correctif** dans une copie séparée (par exemple extraire les fichiers de la base avec `git archive 4f6377ab55e20c7726d509d733aebbe82f9674ca | tar -x -C /tmp/review-base` après `mkdir -p /tmp/review-base`, puis y copier les nouveaux tests de la PR depuis le dépôt courant) et le **vert après correctif** sur le head. Le rapport du run d'origine affirmait avoir obtenu le rouge puis 48 tests verts : ne le prends pas comme preuve suffisante. Distingue une preuve historique de l'ordre des travaux et une reproduction actuelle ; signale honnêtement ce qui ne peut pas être prouvé.
   Exécute réellement `flutter pub get` si nécessaire, puis :
   `flutter test test/ios_recaptcha_uiscene_wiring_test.dart test/core/helper/firebase_auth_error_messages_test.dart test/core/helper/phone_auth_helper_test.dart test/services/auth_service_test.dart test/services/auth_service_phone_auth_diagnostics_test.dart test/integration/auth_flow_test.dart test/presentation/auth test/presentation/screens/auth`
   puis `flutter analyze` sur les fichiers Dart modifiés.
   La suite complète de l'app est lancée en parallèle dans un autre workflow ; ne relance pas toute la suite ici.
3. **Documentation** : une ligne dans `CHANGELOG.md` (quoi et pourquoi), et mise à jour exacte de `docs/CODEMAPS/ios.md` et `docs/CODEMAPS/auth.md`.
4. **Fichiers inutiles** : aucun prompt, rapport temporaire, journal, fichier hors périmètre, secret ou donnée personnelle ajouté. Vérifie aussi `git diff --check`.

## Nouveauté depuis la revue précédente
- Revue précédente (lifeos-ci run 52621588538, sur d3fa800e) : APPROVE sans bloquant. Mais la revue de la PR jumelle Galass_Driver #35 a ensuite trouvé que le démarrage à froid n'était pas traité (pas de surcharge de scene(_:willConnectTo:options:)), et le SceneDelegate de Rider avait le même code. Elle a aussi signalé un double appel possible à Auth.auth().canHandle(url) dans openURLContexts avec le plugin firebase_auth.
- Correction du démarrage à froid : LordThiouk/lifeos-ci run 52665324588 (fix-rider-coldstart-pr75), 3 commits ajoutés de d3fa800e à 5f81d9ba (test rouge, correction de ios/Runner/SceneDelegate.swift, CHANGELOG et codemaps). Prompt reproduit en annexe finale.
- Vérifie en priorité :
  1. Le retour reCAPTCHA Safari est-il maintenant traité au démarrage à froid ET avec l'app déjà ouverte ? Lis `git diff d3fa800ebb620448577cb1a983d1410179a3831b...5f81d9ba3849fb9d32ca25bad2009a87abe85636` et ios/Runner/SceneDelegate.swift en entier. Vérifie dans le cache pub du plugin firebase_auth installé (version de pubspec.lock) quelles méthodes de scène le plugin implémente, et si le nouvel appel dans scene(_:willConnectTo:options:) fait double emploi avec le plugin ou avec le relais de Flutter.
  2. Le double appel à Auth.auth().canHandle(url) dans scene(_:openURLContexts:) est-il sans risque ? Réponds avec les lignes du plugin à l'appui ; dis si c'est bloquant ou non.
  3. Preuve TDD : rejoue toi-même le nouveau test sur d3fa800ebb620448577cb1a983d1410179a3831b (dans un worktree sous /tmp) : il doit être ROUGE ; puis sur le head : VERT. Vérifie que le test n'a pas été modifié entre le commit rouge et le head (`git diff <commit rouge> 5f81d9ba3849fb9d32ca25bad2009a87abe85636 -- test/`).
  4. Le test vérifie-t-il réellement le comportement attendu ou seulement la présence de texte ? Signale la limite.
  5. CHANGELOG et codemaps cohérents avec le code ; aucun fichier inutile ajouté.
  6. Lance flutter test complet (timeout 900) et flutter analyze sur les fichiers Dart modifiés ; donne les nombres exacts.
- Rappelle clairement qu'aucun build Xcode ni essai iPhone n'est possible ici et ce qui reste donc à vérifier sur appareil.

## Recherches et sorties
- Exclus `node_modules`, `.git`, `dist`, `build`, `.dart_tool`, `ios/Pods` et les dossiers vendorés de chaque `rg`, `grep`, `find` ou glob (ex. `rg --glob '!node_modules' --glob '!.git' --glob '!dist' --glob '!build' ...`). Arrête-toi après deux passes vides.
- **Ne liste pas toutes les branches distantes** : pas de `git branch -a`, `git branch -r`, `git ls-remote` sans filtre, `git show-ref` ou `git fetch --all`. N'utilise que les SHA fixés ci-dessus.
- Le run précédent a été signalé à tort comme ayant atteint une limite d'utilisation, parce que des noms de branches contiennent `f429` et parce que certains codes d'erreur Firebase contiennent le terme `quota-exceeded`. Redirige les longs diffs et les sorties de tests vers des fichiers de `/tmp`, et lis-les de façon ciblée. Dans ton rapport, quand tu dois parler de cet état Firebase, tu peux l'écrire `[code Firebase de dépassement]` ou citer une version paraphrasée, sans omettre le constat lui-même. Reste factuel et complet.

## Livrable obligatoire
Écris le rapport complet dans **`/tmp/task_done.md`** (emplacement attendu par le workflow ; ne crée pas `task_done.md` dans le dépôt). Écris-le en une seule fois, seulement quand la revue est terminée.
- Ligne 1 exactement : `{"status":"pass"}` si APPROVE, ou `{"status":"fail"}` si REQUEST_CHANGES.
- Ligne 2 : `VERDICT: APPROVE` ou `VERDICT: REQUEST_CHANGES`.
- Ensuite, en français, le **contenu complet** de la revue : SHA vérifié, verdict, tableau ou liste de chaque exigence du prompt d'origine avec son résultat, preuves TDD rouge et vert (commandes et sorties exactes), analyse, vérification de `CHANGELOG.md` et des `docs/CODEMAPS/`, fichiers inutiles, tous les problèmes bloquants et non bloquants avec fichier et ligne et correction recommandée. Ne te limite pas à un résumé.
- Ne donne pas `pass` si un point bloquant existe ou si une preuve essentielle manque.

Termine immédiatement après avoir écrit `/tmp/task_done.md`.

---

## Annexe — prompt d'origine (référence pour la revue uniquement)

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



## Annexe finale — prompt de la correction du démarrage à froid (référence pour la revue uniquement)

# Corriger le retour reCAPTCHA iOS au démarrage à froid — Galass_Rider PR #75

## État de départ
- Branche existante : fix/ios-recaptcha-uiscene-otp. PR brouillon : https://github.com/LordThiouk/Galass_Rider/pull/75.
- Commit de départ : d3fa800ebb620448577cb1a983d1410179a3831b. Commit de base de la PR : 4f6377ab55e20c7726d509d733aebbe82f9674ca.
- Si tu reprends après une interruption, regarde git status et git log -5 puis continue à la première étape non faite.
- Durée totale : 29 minutes. Travaille seul, sans sous-agents, sans recherche web. Commence immédiatement.

## Problème
ios/Runner/SceneDelegate.swift ne surcharge que scene(_:openURLContexts:). Quand l'app est lancée à froid par le retour reCAPTCHA de Safari, UIKit transmet l'URL dans connectionOptions.urlContexts de scene(_:willConnectTo:options:), et scene(_:openURLContexts:) n'est pas appelé. Le plugin firebase_auth (version 6.5.0 dans ce dépôt) ne relaie pas cette URL initiale à Firebase Auth, donc le retour est perdu.
FirebaseApp.configure() est déjà appelé dans AppDelegate.application(_:didFinishLaunchingWithOptions:), avant la connexion de la scène.

## Correction attendue
- Dans ios/Runner/SceneDelegate.swift, surcharge scene(_:willConnectTo:options:). Pour chaque urlContext de connectionOptions.urlContexts, appelle Auth.auth().canHandle(urlContext.url), puis appelle super.scene(scene, willConnectTo: session, options: connectionOptions) pour que Flutter et les autres plugins reçoivent toujours l'événement.
- Vérifie dans le cache pub du plugin firebase_auth 6.5.0 qu'il ne traite pas déjà cette URL initiale. S'il la traite déjà, ne la traite pas une seconde fois et explique-le dans le rapport.
- Garde FirebaseAuth importé. Ne modifie pas scene(_:openURLContexts:), AppDelegate.swift, Info.plist ni project.pbxproj.
- Vérifie la syntaxe Swift avec swiftc -parse ios/Runner/SceneDelegate.swift si swiftc existe. N'installe aucun outil. Signale qu'aucun build Xcode n'est possible sur ce runner Linux.

## Étapes, dans l'ordre (TDD strict)
1. Ajoute dans test/ios_recaptcha_uiscene_wiring_test.dart un test qui exige la surcharge de scene(_:willConnectTo:options:), le parcours de connectionOptions.urlContexts, l'appel à Auth.auth().canHandle dans cette méthode et l'appel à super.scene(scene, willConnectTo:...). Extrais le corps de cette méthode de façon robuste. Lance le test et constate le ROUGE avant de toucher à SceneDelegate.swift. Commit seul : wip: test rouge démarrage à froid iOS.
2. Applique la correction dans ios/Runner/SceneDelegate.swift. Relance le même test sans le modifier et constate le VERT. Commit distinct : wip: démarrage à froid iOS.
3. Ajoute une ligne dans CHANGELOG.md : quoi (retour reCAPTCHA iOS traité au démarrage à froid), pourquoi, et PR #75. Mets à jour docs/CODEMAPS/auth.md et docs/CODEMAPS/ios.md pour décrire ce chemin. Commit : wip: changelog et codemaps démarrage à froid.
4. Lance réellement flutter test test/core/helper/firebase_auth_error_messages_test.dart test/ios_recaptcha_uiscene_wiring_test.dart test/services/auth_service_phone_auth_diagnostics_test.dart. Lance flutter analyze test/ios_recaptcha_uiscene_wiring_test.dart. Tous ces tests doivent passer.
5. Une fois tout commité, lance flutter test complet avec timeout 600. S'il est interrompu, indique-le honnêtement.
- Si Flutter n'est pas dans le PATH : export PATH=/opt/hostedtoolcache/flutter/stable-3.44.9-x64/flutter/bin:$PATH.

## Règles d'exécution
- Ne corrige que ce point. Ne touche pas aux autres fichiers de la PR, aux dépendances, à Android, à la version de l'app, aux ISA ni à .github/workflows. Annule les changements involontaires de pubspec.lock ou de fichiers générés.
- Fais un commit local wip: <étape> après chaque sous-étape.
- Ne pousse rien, ne fusionne rien, ne crée pas de PR, ne change pas de branche, ne réécris pas l'historique. Le workflow pousse sur la branche existante.
- Sauvegarde les sorties de test dans /tmp/rider-tests/ avant chaque commit. Avant le dernier commit, lance gitleaks detect --redact --log-opts=d3fa800ebb620448577cb1a983d1410179a3831b..HEAD (ou gitleaks git --redact avec la même option). Aucun secret ni numéro réel.
- Pour chaque rg, grep, find ou glob, exclus node_modules, .git, dist, build, .dart_tool, ios/Pods et les dossiers vendorisés. Arrête après deux passes vides.
- Borne chaque commande longue avec timeout et affiche seulement un court résumé. N'utilise pas de commandes interactives.
- N'affiche pas la liste des branches distantes : pas de git branch -a, git branch -r, git ls-remote ni git show-ref.
- N'affiche pas dans les journaux les codes Firebase de plafond ou de saturation, ni la clé Google Maps d'AppDelegate.swift. Redirige les sorties de test vers /tmp/rider-tests/ et affiche un résumé rédigé.
- Vérifie git status et git diff --name-only d3fa800ebb620448577cb1a983d1410179a3831b à la fin : aucun prompt, rapport, journal ou fichier inutile.

## Rapport final
Seulement quand tout est terminé et commité, écris /tmp/task_done.md puis arrête-toi immédiatement. Ne l'écris pas avant : ce fichier arrête l'agent.
- Première ligne, JSON strict : {"status":"pass"} si la correction est faite et prouvée, sinon {"status":"fail"}.
- Ensuite : commits, fichiers modifiés, preuve ROUGE puis VERT, commandes exécutées, nombre de tests réussis, échoués et ignorés, résultat de flutter analyze, de swiftc -parse et de la suite complète, et ce qui reste.
