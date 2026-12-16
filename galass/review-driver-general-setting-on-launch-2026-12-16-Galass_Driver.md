# Task — revue lecture seule du correctif general-setting au lancement — Galass_Driver PR #23

Agent: **task** (opencode). **REVUE EN LECTURE SEULE** de la PR #23 de `LordThiouk/Galass_Driver`, branche `fix/driver-general-setting-on-launch-2026-12-16` (HEAD attendu `a6b4233b13003be3197c1ba332a79c4b0d699204`), base `main`.

## Contexte du correctif
Quand le chauffeur n'est pas connecté, `SplashController.gotoNextPage()` quittait avant `getGSData()`, donc `general-setting` n'était pas téléchargé et l'écran de connexion gardait l'ancienne liste de pays (Sénégal seul), même si l'admin avait activé d'autres pays (United States +1).
`FirebasePhoneAuthController` est `permanent: true` et lisait `operating_country` seulement dans `onInit()`, avant le splash.
Attendu : télécharger et enregistrer `general-setting` à chaque lancement, y compris sans session, sans bloquer le démarrage si le réseau échoue (garder le cache local) ; rafraîchir la liste des pays de connexion depuis les réglages frais ; garder le défaut (Sénégal si liste vide, premier pays, ou le choix de l'utilisateur s'il est encore dans la liste) ; afficher tous les pays renvoyés.

## Règles absolues
- Ne modifie AUCUN fichier du dépôt, ne crée aucun fichier dans le dépôt (pas de rapport, pas de prompt). Tu peux installer un outil hors du dépôt (par exemple Flutter dans `/tmp` ou `$HOME`) si nécessaire pour lancer les tests, sans toucher aux fichiers suivis.
- Aucun `git commit`, aucun `git push`, aucun merge, aucun commentaire ni changement d'état de la PR.
- N'affiche aucune clé, aucun jeton, aucun secret.
- Recherches : exclure `node_modules`, `.git`, `build`, `ios/Pods`, `.dart_tool`. Arrête après deux recherches vides.
- N'invente aucun résultat de test. Si une commande n'a pas pu tourner, dis-le tel quel.

## Étapes
1. `git rev-parse HEAD` et `git fetch origin main` (si le fetch échoue, utilise `origin/main` local et dis-le).
2. `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`. Lis le diff complet et les deux nouveaux tests.
3. Contrôles :
   1. Splash : sans session (token vide), `general-setting` est bien téléchargé et enregistré en local avant la navigation sans session ; avec session, le parcours existant reste correct et il n'y a pas de double appel inutile ; en cas d'échec réseau / statut != 200 / exception, le cache local est conservé et la navigation continue (pas de blocage du splash, pas d'erreur bloquante nouvelle sans session).
   2. Pays : `FirebasePhoneAuthController` relit `operating_country` après le téléchargement et notifie l'UI (`update`/`_refresh`) ; SN + US apparaissent tous les deux ; défaut conservé ; le choix utilisateur encore valide n'est pas écrasé ; pas de régression sur la normalisation du téléphone / dial code.
   3. Risques : démarrage, hors-ligne, auth, contrôleur permanent, timing (la liste est-elle rafraîchie avant que l'écran de connexion soit visible, ou seulement après ?), exceptions non attrapées, `Get.find` d'un contrôleur non enregistré.
   4. Tests : les deux nouveaux tests prouvent-ils vraiment (a) le chargement de `general-setting` sans session et (b) la mise à jour SN + US ? Sont-ils susceptibles de passer même si le bug existe ?
   5. Exécution réelle : lance `flutter test` sur les deux nouveaux tests et sur les tests auth liés (`test/data/controller/firebase_phone_auth_errors_test.dart`, `test/core/helper/phone_auth_helper_test.dart`, `test/presentation/screens/auth/login/login_crashlytics_debug_panel_test.dart`, `test/presentation/auth/`), puis `flutter analyze` sur les fichiers touchés. Le run de build a constaté que `flutter` et `dart` n'étaient pas dans le PATH. Si c'est encore le cas, essaie d'installer Flutter (version du projet, voir `pubspec.yaml` / SDK) hors du dépôt, par exemple avec `git clone --depth 1 -b stable https://github.com/flutter/flutter.git /tmp/flutter` puis `/tmp/flutter/bin/flutter`. Si l'installation est impossible, dis pourquoi avec la sortie réelle. Ne modifie pas les fichiers du dépôt pour faire passer les tests ; si `flutter pub get` crée des fichiers non suivis, liste-les et ne les committe pas.
   6. Périmètre : seulement les 4 fichiers du correctif ; aucun prompt, rapport ou log ; aucun secret ajouté. Lance `gitleaks` sur `origin/main..HEAD` si disponible.
   7. `git status --porcelain` à la fin : indique s'il est vide, et liste tout fichier non suivi créé par les tests ou `pub get`.
4. Si un contrôle ne peut pas être exécuté, dis-le tel quel.

## Sortie (écris dans `/tmp/task_done.md` ET sur stdout, rien dans le dépôt)
```
VERDICT: PASS|FAIL
HEAD: <sha>
FICHIERS MODIFIÉS: <liste>
CONTRÔLES:
- 1 Splash sans session / fallback: OK|KO — détail
- 2 Rafraîchissement pays: OK|KO — détail
- 3 Risques démarrage/hors-ligne/auth: OK|KO — détail
- 4 Qualité des tests: OK|KO — détail
- 5 flutter test / flutter analyze: OK|KO|NON EXÉCUTÉ — sortie réelle résumée
- 6 Périmètre/secrets: OK|KO — détail
- 7 git status: <état>
FINDINGS:
- [SEVERITY] fichier:ligne — résumé
PREUVE: extraits de commandes
```
PASS seulement si le correctif est correct, les tests prouvent le comportement, et `flutter test` ainsi que `flutter analyze` ont réellement réussi. Si les tests n'ont pas pu être exécutés, le verdict ne peut pas être PASS : mets FAIL ou indique clairement NON EXÉCUTÉ avec VERDICT: FAIL, sans inventer. Si FAIL : liste les correctifs minimaux, **ne les applique pas**.
