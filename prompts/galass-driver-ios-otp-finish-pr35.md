# Terminer le correctif iOS Firebase Phone Auth — Galass_Driver PR #35

## État de départ
- Branche existante : fix/ios-recaptcha-uiscene-otp. PR brouillon : https://github.com/LordThiouk/Galass_Driver/pull/35.
- Commit WIP de départ : 209a68096715ad956396c53aa263f918b5f7787c. Commit de base : cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c.
- Le run précédent s'est arrêté par manque de temps. Reprends à partir du WIP, sans tout recommencer. Si tu reprends toi-même après une interruption, regarde git status et git log -5 puis continue à la première étape non faite.
- Durée totale : 29 minutes. Travaille seul, sans sous-agents, sans recherche web. Commence immédiatement.
- Fichiers du WIP : ios/Runner/SceneDelegate.swift, ios/Runner/Info.plist, ios/Runner.xcodeproj/project.pbxproj, lib/core/helper/firebase_auth_error_messages.dart, lib/data/controller/auth/firebase_phone_auth_controller.dart, test/data/controller/firebase_phone_auth_crashlytics_test.dart, test/data/controller/firebase_phone_auth_errors_test.dart, test/ios_runner_wiring_test.dart.

## Exigences d'origine à vérifier et compléter
Contexte : un client iOS (Galass Driver 1.2.4 (66)) passe par le fallback reCAPTCHA Safari (galass.firebaseapp.com) puis échoue immédiatement dans verificationFailed avec le message générique « La connexion a échoué. Réessaie. » (cas default: de firebase_auth_error_messages.dart), sans rien remonter dans Crashlytics.

1. Relais URL UIScene pour Firebase Phone Auth sur iOS. Inspecte ios/Runner/Info.plist, ios/Runner/AppDelegate.swift et ios/Runner.xcodeproj/project.pbxproj, notamment UIApplicationSceneManifest (UISceneDelegateClassName). ios/Runner/SceneDelegate.swift doit hériter de FlutterSceneDelegate, être enregistré dans project.pbxproj et Info.plist, et relayer scene(_:openURLContexts:) à Auth.auth().canHandle(url) (import FirebaseAuth) avant super.scene(scene, openURLContexts: URLContexts), et aussi application(_:open:options:) si nécessaire, sans casser FlutterImplicitEngineDelegate ni les plugins Flutter (Google Sign-In, APNs, etc.). Vérifie la syntaxe Swift et l'intégrité de project.pbxproj (aucune référence cassée). Si un outil de vérification Swift n'existe pas sur ce runner Linux, fais la vérification statique possible et signale la limite, sans installer d'outil.
2. Dans lib/core/helper/firebase_auth_error_messages.dart, ces codes iOS qui tombaient dans default: doivent avoir un message français propre : missing-client-identifier, web-internal-error, web-network-request-failed, app-verification-user-interaction-failure, keychain-error, invalid-client-id, unauthorized-domain, billing-not-enabled, sms-not-sent, region-not-enabled. Ne jamais exposer e.message brut ni le numéro de téléphone (ISC-53 / D-3).
3. Dans lib/data/controller/auth/firebase_phone_auth_controller.dart, pour verificationFailed et les FirebaseAuthException dans _signInWithCredential / verifyOtp, enregistrer une anomalie non fatale dans Crashlytics si firebase_crashlytics est déjà dans pubspec.yaml, de façon sûre et testable (injection ou garde) sans casser les tests unitaires. Contenu : uniquement le code et l'étape (sendOtp / verifyOtp / signIn), jamais le numéro de téléphone ni e.message.
4. TDD strict : tests d'abord, rouges avant le correctif, verts après, réellement exécutés.
5. Documentation : CHANGELOG.md et docs/CODEMAPS/.

Conserve ce qui est déjà correct et ne corrige que ce qui manque.

## Étapes, dans l'ordre
### A. Délai de 120 secondes (TDD strict)
- FirebaseAuth.instance.verifyPhoneNumber dans lib/data/controller/auth/firebase_phone_auth_controller.dart n'indique aujourd'hui aucun timeout (30 s par défaut).
- Écris d'abord un test qui vérifie que cet appel passe timeout: Duration(seconds: 120). Lance ce test et constate le ROUGE avant de modifier le code de production.
- Commite ce test seul : wip: test rouge délai 120 s.
- Ajoute ensuite timeout: const Duration(seconds: 120) à l'appel, relance le test et constate le VERT. Commit distinct : wip: délai 120 s.

### B. Preuve rouge/vert des tests existants de la PR
- Crée un worktree détaché hors du dépôt : git worktree add --detach /tmp/driver-base cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c.
- Copie dans ce worktree les trois fichiers de test de la PR (crashlytics, mapping, câblage iOS), tels qu'ils sont dans 209a6809, sans copier le code corrigé.
- Lance-les dans le worktree : ils doivent être ROUGES. Lance chaque fichier séparément ou vérifie le résultat par fichier, pour prouver que chacun échoue à cause de l'absence du correctif (mapping : échec d'assertion). Une compilation impossible parce qu'elle cite une nouvelle API est acceptable si tu l'expliques ; complète éventuellement par un test qui compile sur la base pour prouver le comportement.
- Lance les mêmes tests sur la branche : ils doivent être VERTS.
- Supprime ensuite ce worktree (/tmp seulement). Ne change pas de branche dans le dépôt principal.

### C. Compléter les exigences restantes
- Ajoute les tests ou corrections encore nécessaires. Pour toute correction restante, écris d'abord son test, montre-le rouge, commite le test, puis corrige et montre-le vert.
- Ajoute une ligne dans CHANGELOG.md : quoi (correctif iOS du retour reCAPTCHA, messages, Crashlytics, délai de 120 s), pourquoi, et PR #35.
- Mets à jour docs/CODEMAPS/auth.md, et docs/CODEMAPS/integrations.md ou toute autre codemap concernée (Firebase Auth, Crashlytics, iOS).
- Commit : wip: changelog et codemaps.

### D. Vérifications finales
- Lance réellement flutter test sur les trois fichiers de test de la PR, le test du délai, et les autres tests d'authentification liés : test/data/controller/auth, test/data/repo/auth/firebase_auth_repo_test.dart, test/core/helper/phone_auth_helper_test.dart, test/presentation/auth.
- Lance flutter analyze uniquement sur les fichiers Dart modifiés par la PR (git diff --name-only cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c).
- Tous les tests ciblés doivent passer. Corrige seulement les régressions liées à cette PR.
- Écris la documentation avant les tests longs et assure-toi que tout le travail est commité avant de lancer la suite complète.
- Si le temps le permet (vise avant la 20e minute), lance flutter test complet avec une limite de temps. S'il est interrompu ou non lancé, indique-le honnêtement.
- Si Flutter n'est pas dans le PATH : export PATH=/opt/hostedtoolcache/flutter/stable-3.44.9-x64/flutter/bin:$PATH.

## Règles d'exécution
- Fais un commit local wip: <étape> après chaque sous-étape, et au moins toutes les 15 minutes. Premier commit attendu : le test rouge du délai de 120 s.
- Ne pousse rien, ne fusionne rien, ne crée pas de PR, ne change pas de branche, ne réécris pas l'historique. Le workflow pousse sur la branche existante et garde la PR #35 en brouillon. Ne pas fusionner.
- Ne modifie pas les dépendances, Android, la version de l'app, les ISA ni .github/workflows. Annule les changements involontaires de pubspec.lock ou fichiers générés causés par les tests.
- Sauvegarde les sorties de test dans /tmp/driver-tests/ avant chaque commit. Avant le dernier commit, lance gitleaks detect --redact --log-opts=cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c..HEAD (ou gitleaks git --redact avec la même option). Les faux secrets éventuels sont générés pendant les tests, jamais écrits en dur. Aucun secret ni numéro réel.
- Pour chaque rg, grep, find ou glob, exclus node_modules, .git, dist, build, .dart_tool, ios/Pods et les dossiers vendorisés (ex. rg --glob '!node_modules' --glob '!.git' --glob '!build' ...). Arrête après deux passes vides.
- Borne chaque commande longue avec timeout et affiche seulement un court résumé. N'utilise pas de commandes interactives.
- N'affiche pas la liste des branches distantes : pas de git branch -a, git branch -r, git ls-remote ni git show-ref.
- Évite d'afficher dans les journaux le code Firebase suivant, cité seul sur la ligne suivante :

    quota-exceeded

  Plus généralement, n'affiche aucun code Firebase de plafond ou de saturation à côté d'un terme anglais signalant une anomalie. Ces associations déclenchent à tort le détecteur de limites du workflow. Redirige les sorties de test et d'analyse vers /tmp/driver-tests/, puis affiche un résumé rédigé. Cible les lignes utiles lors des lectures. Ne supprime ni ne modifie le comportement existant de ces codes.
- Vérifie git status et git diff cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c --name-only à la fin : aucun prompt, rapport, journal ou fichier inutile dans le dépôt.

## Rapport final
Seulement quand tout est terminé et commité, écris /tmp/task_done.md puis arrête-toi immédiatement. Ne l'écris pas avant : ce fichier arrête l'agent.
- Première ligne, JSON strict : {"status":"pass"} si toutes les exigences obligatoires sont prouvées, sinon {"status":"fail"}.
- Ensuite : commits, fichiers modifiés, exigences d'origine complétées, preuves ROUGE puis VERT (délai de 120 s et chaque test existant sur la base), commandes réellement exécutées, nombre de tests réussis, échoués et ignorés, résultat de flutter analyze, état de la suite complète, et ce qui reste éventuel.
