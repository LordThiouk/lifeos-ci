# Passe de correction — PR #23 Galass_Driver — general-setting au lancement

Tu travailles sur la branche courante `fix/driver-general-setting-on-launch-2026-12-16` (PR #23, HEAD attendu `a6b4233b13003be3197c1ba332a79c4b0d699204`). Ne crée pas d'autre branche.

## Contexte
La revue opencode du run lifeos-ci `49919750963` a rendu **FAIL** pour deux motifs, alors que le correctif lui-même (splash sans session + rafraîchissement des pays) a été jugé OK :
1. Aucun test n'exerce le câblage splash → `FirebasePhoneAuthController`. Le contrôleur n'est pas enregistré dans le test splash, et `refreshOperatingCountries()` est appelé directement dans le test auth. Supprimer `_refreshPhoneAuthCountries()` ou ne pas appeler `update()` ne ferait échouer aucun test.
2. `flutter analyze` sur les fichiers touchés sort en exit 1 : « 2 issues found », deux infos `deprecated_member_use` liées à `package:flutter/material.dart` :
   - `test/data/controller/splash/splash_controller_general_setting_test.dart:1` (nouveau)
   - `lib/data/controller/auth/firebase_phone_auth_controller.dart:3` (préexistant)
   La revue a utilisé Flutter stable 3.50.3. La prod Galass est épinglée sur Flutter **3.44.8** : toute correction doit rester compatible avec 3.44.8. N'introduis pas de syntaxe ou d'API apparue après 3.44.8.

## À faire
1. **Test splash → FirebasePhoneAuthController**
   Dans `test/data/controller/splash/splash_controller_general_setting_test.dart`, ajoute un test qui :
   - enregistre un vrai `FirebasePhoneAuthController` dans GetX, initialisé avec l'ancien cache (Sénégal seul) ;
   - appelle `SplashController.gotoNextPage()` **sans session** (token vide), avec une réponse `general-setting` qui renvoie SN + US ;
   - vérifie que `countryList` du contrôleur contient bien SN et US ;
   - vérifie que les écouteurs GetBuilder sont notifiés (`update()`), par exemple en comptant les reconstructions d'un `GetBuilder<FirebasePhoneAuthController>` monté avant l'appel, ou un listener équivalent réel.
   Le test doit échouer si `_refreshPhoneAuthCountries()` est supprimé, ou si `update()` n'est plus appelé lors du rafraîchissement. Ne contourne pas cette exigence en appelant `refreshOperatingCountries()` directement depuis le test.
   Si c'est simple, ajoute aussi le cas HTTP 200 avec un statut métier différent de `success` : le cache local est conservé et la navigation sans session continue.

2. **flutter analyze**
   Lis la sortie réelle de `flutter analyze` sur les 4 fichiers de la PR et corrige les `deprecated_member_use`.
   - Corrige celui du nouveau test.
   - Corrige aussi celui de `lib/data/controller/auth/firebase_phone_auth_controller.dart:3` seulement si c'est propre et sans risque, puisque ce fichier est déjà dans la PR.
   - Reste compatible Flutter 3.44.8. Si un symbole n'est déprécié que sur une version plus récente, dis-le et choisis une forme valide sur 3.44.8 et sur la version disponible.
   - Ne masque pas un vrai problème par un ignore large si une correction propre existe.

3. **Vérifications**
   - Le run précédent n'avait pas Flutter dans le PATH. Si c'est encore le cas, installe Flutter hors du dépôt, par exemple `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter.git /tmp/flutter` (ou le tag 3.44.8 disponible), puis utilise `/tmp/flutter/bin/flutter`. Indique la version exacte (`flutter --version`). Si 3.44.8 est impossible, utilise la version disponible et dis-le.
   - Lance `flutter test` sur :
     - `test/data/controller/splash/splash_controller_general_setting_test.dart`
     - `test/data/controller/auth/firebase_phone_auth_country_refresh_test.dart`
     - les tests auth liés : `test/data/controller/firebase_phone_auth_errors_test.dart`, `test/core/helper/phone_auth_helper_test.dart`, `test/presentation/screens/auth/login/login_crashlytics_debug_panel_test.dart`, `test/presentation/auth/`
   - Lance `flutter analyze` sur les fichiers touchés et donne la sortie réelle et le code de sortie.
   - N'invente aucun résultat.
   - `gitleaks` sur `origin/main..HEAD` si disponible.
   - Aucun fichier inutile (prompt, rapport, log) dans le dépôt. Si `flutter pub get` modifie `pubspec.lock` ou crée des artefacts, ne les committe pas.
   - Ne change pas le comportement produit déjà validé, sauf si un test révèle un vrai bug ; dans ce cas, corrige le minimum et explique.

4. **Commit**
   Commit propre sur `fix/driver-general-setting-on-launch-2026-12-16`, message : `test(driver): prouve le rafraîchissement des pays depuis le splash et rend analyze vert`
   Ne pousse pas toi-même : le workflow pousse la branche.

## Interdits
- Jamais `main` en écriture, jamais de merge, jamais de tag, de release ni de Codemagic.
- N'ajoute aucun prompt, rapport ou log dans le dépôt.
- N'affiche aucun secret.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`. Arrête après deux recherches vides.

## Compte rendu
Écris `/tmp/task_done.md` avec : SHA du commit, `git diff --stat` par rapport au HEAD précédent et par rapport à `origin/main`, liste des fichiers, sortie réelle de `flutter test` et `flutter analyze` avec la version Flutter, résultat gitleaks.
