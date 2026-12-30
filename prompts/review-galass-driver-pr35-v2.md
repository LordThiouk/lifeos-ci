# Revue de code pré-merge (2e passe) — Galass_Driver PR #35

Tu es le relecteur de code indépendant (code-review + sécurité + qualité) avant fusion de la PR : https://github.com/LordThiouk/Galass_Driver/pull/35
- Branche de la PR : `fix/ios-recaptcha-uiscene-otp`, head `36ed96fe468c37a317892c7b76de02378594f8e3`.
- Base : `main`, `cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c`.
- Tu travailles sur la branche de revue séparée `verify/driver-pr35-review-2`, créée depuis ce même head.
- Run d'origine : LordThiouk/lifeos-ci run 52337477488.
- Run de finition : LordThiouk/lifeos-ci run 52633559099.
- Même type de correctif que Galass_Rider PR #75.

## Lecture seule — priorité sur le préambule
**NE MODIFIE AUCUN FICHIER DU DÉPÔT. NE FAIS AUCUN COMMIT NI PUSH, AUCUN MERGE.** Ces consignes remplacent les consignes générales du préambule qui demandent de committer ou de corriger. N'écris pas de commentaire sur la PR. Si un test échoue, signale-le sans le corriger.
Pour tous les tests, n'écris les fichiers temporaires et journaux que dans `/tmp` (par exemple `/tmp/review-notes.md` pour tes notes intermédiaires).
Avant de terminer, vérifie `git status --porcelain` : si les outils Flutter ont modifié ou créé des fichiers incidemment, restaure uniquement ces changements locaux dans la copie de travail (le workflow sauvegarde automatiquement toute modification laissée dans le dépôt). Reste sur la branche de revue ; pour tester l'état avant correctif, utilise un dossier séparé sous `/tmp`.
Interdits : secrets, accès au VPS, SSH, push, merge, force-push. N'affiche jamais de secret.

## Points à vérifier
Vérifie d'abord `git rev-parse HEAD` et signale tout écart avec le head attendu.
Lis en entier `git diff cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c...36ed96fe468c37a317892c7b76de02378594f8e3`, avec `git diff --stat` et `git log --oneline cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c..36ed96fe468c37a317892c7b76de02378594f8e3`.

1. **Conformité aux deux prompts de référence** (reproduits intégralement à la fin) :
   - Prompt d'origine utilisé par LordThiouk/lifeos-ci run 52337477488 : `prompts/galass-driver-ios-recaptcha-uiscene-otp.md` sur `fullrun-prompts`.
   - Prompt de finition : `prompts/galass-driver-ios-otp-finish-pr35.md` sur `fullrun-prompts`.
   Vérifie chaque exigence des deux prompts ; les instructions de lecture seule ci-dessus priment sur leurs consignes d'implémentation et de commit.
   - Relais iOS : `SceneDelegate` relaie les URL Firebase Auth, enregistrement dans `project.pbxproj` et `Info.plist`, compatibilité avec `FlutterImplicitEngineDelegate`, Flutter et les plugins.
   - **Question précise : le relais des URL iOS vers Firebase Auth est-il complet sans modification de `AppDelegate.swift` ?** Réponds explicitement, avec les fichiers et lignes à l'appui. Examine `ios/Runner/AppDelegate.swift`, `ios/Runner/SceneDelegate.swift`, `ios/Runner/Info.plist` et `ios/Runner.xcodeproj/project.pbxproj`, ainsi que les dépendances installées utiles (Flutter, firebase_auth). Vérifie le retour reCAPTCHA Safari dans tous les cas pertinents (démarrage à froid et retour dans l'app déjà ouverte, liens universels ou autres chemins de rappel s'ils sont utilisés), ainsi que la transmission des autres URL aux plugins (Google Sign-In, APNs, etc.). Dis si `application(_:open:options:)` doit aussi relayer les URL et si une absence serait bloquante. Distingue ce qui est prouvé par lecture statique de ce qui nécessiterait un build iOS ou un iPhone.
   - Messages d'erreur traduits en français remplaçant le `e.message` brut ; couverture des dix codes demandés et autres messages existants conservés.
   - Diagnostics Crashlytics : étapes enregistrées, absence de données personnelles.
   - Délai de 120 s pour `verifyPhoneNumber`.
   - Bugs, régressions, sécurité et périmètre.
2. **TDD strict** : les tests ont-ils été écrits avant le correctif ? Reproduis réellement le **rouge avant correctif** dans une copie séparée (par exemple extraire les fichiers de la base avec `git archive cc06f02097b80dcd83bcd9ff0b8d1cb551dabb6c | tar -x -C /tmp/review-base` après `mkdir -p /tmp/review-base`, puis y copier les **versions finales** des tests de la PR depuis le dépôt courant, sans copier le code de production corrigé) et le **vert après correctif** sur le head.
   - Inclus impérativement le test du délai de 120 s, `test/data/controller/firebase_phone_auth_timeout_test.dart`, dans sa **version finale** du head. Ce test a été modifié après le correctif : exécute cette version finale sur la base et sur le head, et rapporte les deux résultats séparément. Examine l'historique de ce fichier et explique ce qui a été modifié après le correctif, et si ces modifications ont affaibli le test ou si le test vérifie toujours réellement le délai de 120 s. Vérifie le comportement aussi bien que possible ; si le test ne fait que lire le texte du code source, signale cette limite.
   - Vérifie le résultat rouge par fichier de test et explique la cause de chaque échec. Si la base ne contient pas un chemin de test existant listé ci-dessous ou si les tests existants y passent, distingue ces cas.
   - Les rapports des runs précédents affirmaient avoir obtenu le rouge puis des tests verts (718 tests réussis après la finition) : ne les prends pas comme preuve suffisante. Distingue une preuve historique de l'ordre des travaux et une reproduction actuelle ; signale honnêtement ce qui ne peut pas être prouvé.
   Exécute réellement `flutter pub get` si nécessaire, puis :
   `flutter test test/data/controller/firebase_phone_auth_crashlytics_test.dart test/data/controller/firebase_phone_auth_errors_test.dart test/data/controller/firebase_phone_auth_timeout_test.dart test/ios_runner_wiring_test.dart test/data/controller/auth test/data/repo/auth/firebase_auth_repo_test.dart test/core/helper/phone_auth_helper_test.dart test/presentation/auth`
   Sur la base, exécute au minimum les quatre fichiers de test ajoutés ou modifiés par la PR dans leur version finale.
   puis `flutter analyze` sur les fichiers Dart modifiés.
   Ne relance pas toute la suite de l'app ici ; concentre-toi sur les tests ciblés et liés à l'authentification pour terminer dans les 29 minutes.
3. **Documentation** : une ligne dans `CHANGELOG.md` (quoi, pourquoi, référence à la PR #35), et mise à jour exacte de `docs/CODEMAPS/auth.md` et `docs/CODEMAPS/integrations.md` (et toute autre codemap concernée).
4. **Fichiers inutiles** : aucun prompt, rapport temporaire, journal, fichier hors périmètre, secret ou donnée personnelle ajouté. Vérifie aussi `git diff --check`.

## Nouveauté depuis la revue précédente
- Revue précédente (lifeos-ci run 52640463887, sur d5085863) : REQUEST_CHANGES. Bloquant B1 : démarrage à froid non traité (pas de surcharge de scene(_:willConnectTo:options:)). Non bloquants : N1 double appel Auth.auth().canHandle(url) dans openURLContexts avec le plugin firebase_auth, N2 tests iOS uniquement textuels, N3 étape verifyOtp difficilement atteignable dans les rapports Crashlytics, N4 clé Google Maps préexistante dans AppDelegate.swift (hors diff).
- Correction du démarrage à froid : LordThiouk/lifeos-ci run 52665319145 (fix-driver-coldstart-pr35), 3 commits ajoutés de d5085863 à 36ed96fe (test rouge, correction de ios/Runner/SceneDelegate.swift, CHANGELOG et codemaps). Prompt reproduit en annexe finale.
- Vérifie en priorité :
  1. Le retour reCAPTCHA Safari est-il maintenant traité au démarrage à froid ET avec l'app déjà ouverte ? Lis `git diff d50858636a164961801d3c527b06a8b461eb32cc...36ed96fe468c37a317892c7b76de02378594f8e3` et ios/Runner/SceneDelegate.swift en entier. Vérifie dans le cache pub du plugin firebase_auth installé (version de pubspec.lock) quelles méthodes de scène le plugin implémente, et si le nouvel appel dans scene(_:willConnectTo:options:) fait double emploi avec le plugin ou avec le relais de Flutter.
  2. Le double appel à Auth.auth().canHandle(url) dans scene(_:openURLContexts:) est-il sans risque ? Réponds avec les lignes du plugin à l'appui ; dis si c'est bloquant ou non.
  3. Preuve TDD : rejoue toi-même le nouveau test sur d50858636a164961801d3c527b06a8b461eb32cc (dans un worktree sous /tmp) : il doit être ROUGE ; puis sur le head : VERT. Vérifie que le test n'a pas été modifié entre le commit rouge et le head (`git diff <commit rouge> 36ed96fe468c37a317892c7b76de02378594f8e3 -- test/`).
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
- Ensuite, en français, le **contenu complet** de la revue : SHA vérifié, verdict, tableau ou liste de chaque exigence des deux prompts de référence avec son résultat, preuves TDD rouge et vert (commandes et sorties exactes), y compris pour la version finale du test du délai de 120 s, réponse explicite sur le relais des URL iOS sans modification de `AppDelegate.swift`, analyse, vérification de `CHANGELOG.md` et des `docs/CODEMAPS/`, fichiers inutiles, tous les problèmes bloquants et non bloquants avec fichier et ligne et correction recommandée. Ne te limite pas à un résumé.
- Ne donne pas `pass` si un point bloquant existe ou si une preuve essentielle manque.

Termine immédiatement après avoir écrit `/tmp/task_done.md`.

---

---

## Annexe 1 — prompt d'origine (run 52337477488, référence pour la revue uniquement)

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

---

## Annexe 2 — prompt de finition (référence pour la revue uniquement)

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


## Annexe finale — prompt de la correction du démarrage à froid (référence pour la revue uniquement)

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
