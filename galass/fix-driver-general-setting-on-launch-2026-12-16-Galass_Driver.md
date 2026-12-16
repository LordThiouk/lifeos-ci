# Correctif — télécharger general-setting à chaque lancement — Galass_Driver

## Contexte
Dans l'app Driver, l'écran de connexion téléphone n'affiche que le drapeau du Sénégal alors que l'admin a activé plusieurs pays (l'API de prod `general-setting` renvoie déjà Senegal +221 et United States +1).
Cause observée sur `main` :
- `lib/data/controller/splash/splash_controller.dart` : dans `gotoNextPage()`, si le token est vide (chauffeur déconnecté), le code appelle `_navigateWithoutSession()` et **retourne avant** `getGSData()`. `general-setting` n'est donc jamais téléchargé quand l'utilisateur n'est pas connecté, et l'app reste sur l'ancienne copie locale (SharedPreferences).
- `lib/data/controller/auth/firebase_phone_auth_controller.dart` : `FirebasePhoneAuthController` est créé `permanent: true` dans `lib/core/di_service/di_services.dart`, et `_initCountryList()` n'est appelé que dans `onInit()`. La liste `operating_country` est donc lue une seule fois, avant tout téléchargement du splash, et n'est plus rafraîchie quand les réglages sont mis à jour.
- L'écran de connexion `lib/presentation/screens/auth/login/login_screen.dart` affiche le pays via `PhoneAuthEntrySection` (`GetBuilder<FirebasePhoneAuthController>`).

Tu travailles sur la branche courante `fix/driver-general-setting-on-launch-2026-12-16` (créée depuis `main`).

## Objectif
1. **Splash, chaque lancement.** `SplashController` doit télécharger `general-setting` et l'enregistrer en local (SharedPreferences, via le stockage existant `storeGeneralSetting` / réglages push / audio) à **chaque lancement**, **y compris quand il n'y a pas de session** (token vide).
   - Ne casse pas la navigation existante : sans session, on continue vers l'onboarding ou l'écran de connexion téléphone comme aujourd'hui ; avec session, le parcours actuel de `getGSData(isRemember)` (maintenance, restauration de session, dashboard) reste le même.
   - Ne bloque pas le démarrage si le réseau échoue : en cas d'échec (réseau, statut != 200, réponse non success, exception), garder proprement le cache local et continuer la navigation. Sans session, ne pas afficher d'erreur bloquante ni laisser l'écran de splash tourner indéfiniment.
   - Évite un double téléchargement inutile dans le même lancement si le chemin avec session appelle déjà `getGSData`.
   - `getGeneralSetting()` est déjà appelé sans en-tête d'auth (`passHeader: false`), donc l'appel sans session est légitime.
2. **Liste des pays à jour.** `FirebasePhoneAuthController` (et donc l'écran de connexion / saisie du téléphone, connexion et inscription) doit refléter `operating_country` tel qu'il est dans les réglages **après** le téléchargement du splash, sans rester figé sur la valeur lue dans `onInit()`.
   - Garde le comportement par défaut : si la liste est vide, Sénégal ; la sélection par défaut reste le premier pays de la liste, sauf si l'utilisateur a déjà choisi un pays encore présent dans la nouvelle liste (dans ce cas, garde son choix).
   - Affiche **tous** les pays renvoyés par `operating_country` (par exemple SN et US), sans en filtrer.
   - `PhoneAuthEntrySection` se reconstruit déjà sur `update()` du contrôleur : assure-toi que le rafraîchissement déclenche bien cette mise à jour. Ne modifie l'écran que si c'est nécessaire.
3. **Tests unitaires ciblés** (nouveaux fichiers sous `test/`, sans supprimer de test existant) qui prouvent :
   - que `SplashController` charge bien `general-setting` (appel au repo / stockage) même quand l'utilisateur n'est **pas** connecté, et que la navigation sans session a toujours lieu, y compris si le chargement échoue (fallback cache) ;
   - que `FirebasePhoneAuthController` reflète une mise à jour de `operating_country` (cache initial Sénégal seul, puis réglages avec SN + US) : la liste contient les deux pays et n'est pas figée sur l'ancien cache.
   Utilise les helpers de test déjà présents (`test/helpers/`) si utiles. Pas de secret en dur dans les tests.
4. **Vérifications.**
   - `flutter pub get` si besoin, puis `flutter test` sur les tests ajoutés et sur les tests auth/splash existants liés (au minimum `test/data/controller/firebase_phone_auth_errors_test.dart`, `test/core/helper/phone_auth_helper_test.dart`, `test/presentation/screens/auth/login/login_crashlytics_debug_panel_test.dart`, `test/presentation/auth/`).
   - `flutter analyze` sur les fichiers touchés.
   - Si Flutter n'est pas dans le PATH, cherche-le (`ls /opt /usr/local ~/flutter 2>/dev/null`, `command -v flutter`) et dis exactement ce que tu as trouvé. N'invente aucun résultat de test.
   - `git diff --stat origin/main...HEAD` (ou `git diff --stat` avant commit) : uniquement les fichiers Dart du correctif et les tests. Pas de changement de version (`pubspec.yaml`, `lib/environment.dart`, `CHANGELOG.md`), pas de fichier iOS/Android.
   - `gitleaks` sur les changements si disponible ; sinon dis-le.
5. **Commit.** Commit propre sur `fix/driver-general-setting-on-launch-2026-12-16`, message : `fix(driver): télécharge general-setting à chaque lancement et rafraîchit les pays de connexion`
   - Commit intermédiaire `wip: <étape>` après chaque sous-étape terminée.
   - Ne pousse pas toi-même : le workflow pousse la branche et ouvre la PR brouillon vers `main`.

## Interdits
- Jamais `main` en écriture, jamais de merge, jamais de tag, de release ni de build Codemagic.
- N'ajoute aucun fichier de prompt, de rapport ou de log dans le dépôt.
- N'affiche aucun secret.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods` (`rg --glob '!node_modules' --glob '!.git' --glob '!build' --glob '!.dart_tool'`). Arrête après deux recherches vides.

## Compte rendu final
Écris `/tmp/task_done.md` avec : le diff résumé (`git diff --stat`), la liste des fichiers modifiés, la sortie réelle de `flutter test` et de `flutter analyze` (ou la raison exacte si non exécutés), le résultat gitleaks, et le SHA du commit.
