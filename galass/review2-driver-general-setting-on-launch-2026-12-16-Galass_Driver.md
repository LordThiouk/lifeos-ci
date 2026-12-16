# Task — nouvelle revue lecture seule — Galass_Driver PR #23 après passe de correction

Agent: **task** (opencode). **REVUE EN LECTURE SEULE** de la PR #23 de `LordThiouk/Galass_Driver`, branche `fix/driver-general-setting-on-launch-2026-12-16`, HEAD attendu `0bbebfe9ee608abde6d7d6345a44a07ac3fe908c`, base `main`.

## Contexte
La revue précédente (run lifeos-ci `49919750963`, HEAD `a6b4233b13003be3197c1ba332a79c4b0d699204`) était **FAIL** pour deux motifs :
1. Aucun test n'exerçait le câblage splash → `FirebasePhoneAuthController` : supprimer `_refreshPhoneAuthCountries()` ou la notification `update()` ne faisait échouer aucun test.
2. `flutter analyze` exit 1, deux infos `deprecated_member_use` liées à `package:flutter/material.dart` : `test/data/controller/splash/splash_controller_general_setting_test.dart:1` et `lib/data/controller/auth/firebase_phone_auth_controller.dart:3`.

La passe de correction (run `49924780945`) a ajouté le commit `0bbebfe` : test splash → contrôleur auth, cas HTTP 200 avec statut métier en échec, et remplacement de l'import `material.dart` par `widgets.dart` dans le contrôleur auth. Elle dit avoir utilisé Flutter 3.44.8.

Attendu du correctif d'origine : télécharger et enregistrer `general-setting` à chaque lancement, y compris sans session, sans bloquer le démarrage si le réseau échoue ; rafraîchir la liste des pays de connexion ; garder le défaut ; afficher tous les pays renvoyés (SN + US).

## Règles absolues
- Ne modifie AUCUN fichier suivi du dépôt, ne crée aucun fichier dans le dépôt. Tu peux installer Flutter hors du dépôt.
- Aucun commit, aucun push, aucun merge, aucun commentaire ni changement d'état de la PR.
- N'affiche aucun secret.
- Recherches : exclure `node_modules`, `.git`, `build`, `ios/Pods`, `.dart_tool`. Arrête après deux recherches vides.
- N'invente aucun résultat. Si une commande n'a pas tourné, dis-le.

## Étapes
1. `git rev-parse HEAD`. `git fetch origin main` si possible, sinon `origin/main` local, et dis-le.
2. Lis `git diff origin/main...HEAD` et `git diff a6b4233b13003be3197c1ba332a79c4b0d699204..HEAD`.
3. Contrôles :
   1. Motif 1 : le nouveau test enregistre-t-il un vrai `FirebasePhoneAuthController` avec l'ancien cache Sénégal seul, appelle-t-il `gotoNextPage()` sans session avec SN + US, vérifie-t-il `countryList` SN + US **et** la notification des écouteurs GetBuilder (`update()`) ? Vérifie, si tu peux sans modifier le dépôt de façon durable, que le test échouerait si `_refreshPhoneAuthCountries()` ou `update()` était retiré. Tu peux faire cette vérification dans une copie temporaire hors du dépôt, ou en raisonnant sur le test si la mutation n'est pas possible ; dis laquelle. Restaure tout fichier si tu as dû le toucher, et prouve que `git status` est propre ensuite.
   2. Motif 2 : `flutter analyze` sur les 4 fichiers de la PR est-il vert (exit 0, aucune issue) ? Indique la version exacte de Flutter. Préfère Flutter **3.44.8** (version prod). Si tu utilises aussi une autre version, donne les deux sorties. Vérifie que le changement d'import reste compatible 3.44.8 et ne casse pas la compilation.
   3. Pas de régression : le comportement splash sans session, le fallback hors ligne, le parcours avec session, et le rafraîchissement des pays restent corrects. Le cas statut métier != success est couvert si le test a été ajouté.
   4. Exécute `flutter test` sur les tests splash/auth de la PR et les tests auth liés (`test/data/controller/firebase_phone_auth_errors_test.dart`, `test/core/helper/phone_auth_helper_test.dart`, `test/presentation/screens/auth/login/login_crashlytics_debug_panel_test.dart`, `test/presentation/auth/`). Donne la sortie réelle.
   5. Périmètre : seulement les 4 fichiers de la PR par rapport à `main` ; aucun prompt, rapport ou log. `gitleaks` sur `origin/main..HEAD`.
   6. `git status --porcelain --untracked-files=all` à la fin.
4. Si Flutter n'est pas installé, installe-le hors dépôt (`git clone` du tag 3.44.8 dans `/tmp/flutter`).

## Sortie (`/tmp/task_done.md` ET stdout, rien dans le dépôt)
```
VERDICT: PASS|FAIL
HEAD: <sha>
FLUTTER: <version exacte>
FICHIERS MODIFIÉS: <liste vs main>
CONTRÔLES:
- 1 Test splash → auth: OK|KO — détail (le test échoue-t-il si le câblage ou update() disparaît ?)
- 2 flutter analyze: OK|KO — sortie réelle, exit code, version
- 3 Régressions: OK|KO — détail
- 4 flutter test: OK|KO — sortie réelle
- 5 Périmètre/secrets/gitleaks: OK|KO — détail
- 6 git status: <état>
FINDINGS:
- [SEVERITY] fichier:ligne — résumé
PREUVE: extraits de commandes
```
PASS seulement si les deux motifs du FAIL précédent sont résolus, si `flutter test` et `flutter analyze` ont réellement réussi, et si le périmètre est propre. Sinon FAIL, avec les correctifs minimaux, **sans les appliquer**.
