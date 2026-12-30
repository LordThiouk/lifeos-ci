# Corriger le retour reCAPTCHA iOS au démarrage à froid — Galass_Driver PR #35

## État de départ
- Branche existante : fix/ios-recaptcha-uiscene-otp. PR brouillon : https://github.com/LordThiouk/Galass_Driver/pull/35.
- Commit de départ : d50858636a164961801d3c527b06a8b461eb32cc. Commit de base de la PR : cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c.
- Si tu reprends après une interruption, regarde git status et git log -5 puis continue à la première étape non faite.
- Durée totale : 29 minutes. Travaille seul, sans sous-agents, sans recherche web. Commence immédiatement.

## Problème
ios/Runner/SceneDelegate.swift ne surcharge que scene(_:openURLContexts:). Quand l'app est lancée à froid par le retour reCAPTCHA de Safari, UIKit transmet l'URL dans connectionOptions.urlContexts de scene(_:willConnectTo:options:), et scene(_:openURLContexts:) n'est pas appelé. Le plugin firebase_auth (version 6.5.2 dans ce dépôt) ne relaie pas cette URL initiale à Firebase Auth, donc le retour est perdu.
FirebaseApp.configure() est déjà appelé dans AppDelegate.application(_:didFinishLaunchingWithOptions:), avant la connexion de la scène.

## Correction attendue
- Dans ios/Runner/SceneDelegate.swift, surcharge scene(_:willConnectTo:options:). Pour chaque urlContext de connectionOptions.urlContexts, appelle Auth.auth().canHandle(urlContext.url), puis appelle super.scene(scene, willConnectTo: session, options: connectionOptions) pour que Flutter et les autres plugins reçoivent toujours l'événement.
- Vérifie dans le cache pub du plugin firebase_auth 6.5.2 qu'il ne traite pas déjà cette URL initiale. S'il la traite déjà, ne la traite pas une seconde fois et explique-le dans le rapport.
- Garde FirebaseAuth importé. Ne modifie pas scene(_:openURLContexts:), AppDelegate.swift, Info.plist ni project.pbxproj.
- Vérifie la syntaxe Swift avec swiftc -parse ios/Runner/SceneDelegate.swift si swiftc existe. N'installe aucun outil. Signale qu'aucun build Xcode n'est possible sur ce runner Linux.

## Étapes, dans l'ordre (TDD strict)
1. Ajoute dans test/ios_runner_wiring_test.dart un test qui exige la surcharge de scene(_:willConnectTo:options:), le parcours de connectionOptions.urlContexts, l'appel à Auth.auth().canHandle dans cette méthode et l'appel à super.scene(scene, willConnectTo:...). Extrais le corps de cette méthode de façon robuste. Lance le test et constate le ROUGE avant de toucher à SceneDelegate.swift. Commit seul : wip: test rouge démarrage à froid iOS.
2. Applique la correction dans ios/Runner/SceneDelegate.swift. Relance le même test sans le modifier et constate le VERT. Commit distinct : wip: démarrage à froid iOS.
3. Ajoute une ligne dans CHANGELOG.md : quoi (retour reCAPTCHA iOS traité au démarrage à froid), pourquoi, et PR #35. Mets à jour docs/CODEMAPS/auth.md et docs/CODEMAPS/integrations.md pour décrire ce chemin. Commit : wip: changelog et codemaps démarrage à froid.
4. Lance réellement flutter test test/data/controller/firebase_phone_auth_crashlytics_test.dart test/data/controller/firebase_phone_auth_errors_test.dart test/data/controller/firebase_phone_auth_timeout_test.dart test/ios_runner_wiring_test.dart test/data/controller/auth test/data/repo/auth/firebase_auth_repo_test.dart test/core/helper/phone_auth_helper_test.dart test/presentation/auth. Lance flutter analyze test/ios_runner_wiring_test.dart. Tous ces tests doivent passer.
5. Une fois tout commité, lance flutter test complet avec timeout 600. S'il est interrompu, indique-le honnêtement.
- Si Flutter n'est pas dans le PATH : export PATH=/opt/hostedtoolcache/flutter/stable-3.44.9-x64/flutter/bin:$PATH.

## Règles d'exécution
- Ne corrige que ce point. Ne touche pas aux autres fichiers de la PR, aux dépendances, à Android, à la version de l'app, aux ISA ni à .github/workflows. Annule les changements involontaires de pubspec.lock ou de fichiers générés.
- Fais un commit local wip: <étape> après chaque sous-étape.
- Ne pousse rien, ne fusionne rien, ne crée pas de PR, ne change pas de branche, ne réécris pas l'historique. Le workflow pousse sur la branche existante.
- Sauvegarde les sorties de test dans /tmp/driver-tests/ avant chaque commit. Avant le dernier commit, lance gitleaks detect --redact --log-opts=d50858636a164961801d3c527b06a8b461eb32cc..HEAD (ou gitleaks git --redact avec la même option). Aucun secret ni numéro réel.
- Pour chaque rg, grep, find ou glob, exclus node_modules, .git, dist, build, .dart_tool, ios/Pods et les dossiers vendorisés. Arrête après deux passes vides.
- Borne chaque commande longue avec timeout et affiche seulement un court résumé. N'utilise pas de commandes interactives.
- N'affiche pas la liste des branches distantes : pas de git branch -a, git branch -r, git ls-remote ni git show-ref.
- N'affiche pas dans les journaux les codes Firebase de plafond ou de saturation, ni la clé Google Maps d'AppDelegate.swift. Redirige les sorties de test vers /tmp/driver-tests/ et affiche un résumé rédigé.
- Vérifie git status et git diff --name-only d50858636a164961801d3c527b06a8b461eb32cc à la fin : aucun prompt, rapport, journal ou fichier inutile.

## Rapport final
Seulement quand tout est terminé et commité, écris /tmp/task_done.md puis arrête-toi immédiatement. Ne l'écris pas avant : ce fichier arrête l'agent.
- Première ligne, JSON strict : {"status":"pass"} si la correction est faite et prouvée, sinon {"status":"fail"}.
- Ensuite : commits, fichiers modifiés, preuve ROUGE puis VERT, commandes exécutées, nombre de tests réussis, échoués et ignorés, résultat de flutter analyze, de swiftc -parse et de la suite complète, et ce qui reste.
