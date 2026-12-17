# Revue avant fusion — Galass_Driver PR #24 (retours client du 17/12/2026)

Dépôt : `LordThiouk/Galass_Driver`. PR #24 : `main...fix/client-feedback-2026-12-17`. HEAD attendu : `3c0599a8` (vérifie le SHA réel avec `git rev-parse HEAD` et signale s'il diffère).
Cette revue est **strictement en lecture seule** et fondée sur des preuves réelles (sorties de commandes).

## Règles absolues
- Ne modifie AUCUN fichier suivi du dépôt et ne crée aucun fichier dans le dépôt. Toute installation ou copie temporaire se fait HORS du dépôt (`/tmp`, `$RUNNER_TEMP`).
- Aucun commit, aucun push, aucun merge, aucun commentaire, aucun changement d'état de la PR.
- N'affiche aucun secret.
- N'invente JAMAIS un résultat : si une commande n'a pas tourné ou a échoué, dis-le explicitement avec la sortie réelle.
- Recherches : exclus `.git`, `build`, `.dart_tool`, `ios/Pods` et dossiers générés de tout `rg`/`grep`/`find` ; arrête-toi après deux passes vides.
- Reste sous ~25 minutes. Gère ton temps : installe Flutter tôt (en arrière-plan si possible) pendant que tu lis le diff.

## Étape 1 — Base de comparaison
- `git rev-parse HEAD`, `git log --oneline origin/main..HEAD` (ou `main..HEAD`), `git diff --stat main...HEAD`, `git diff --name-status main...HEAD`.
- Si `git fetch origin main` échoue faute d'identifiants, utilise `origin/main` local et indique son SHA.
- Fichiers attendus (23, au 17/12/2026) : 17 fichiers lib/ + 6 fichiers test/. Tout autre fichier = à signaler.

## Étape 2 — Vérifier les 5 correctifs ligne par ligne (`git diff main...HEAD`)
1. **Préremplissage nom/prénom sur « Compléter le profil »** : `firstname`/`lastname` saisis à l'inscription (ou renvoyés par le backend) arrivent bien dans `profile_complete_controller.dart` et préremplissent `firstNameController`/`lastNameController`. Une valeur vide ne doit JAMAIS écraser une saisie de l'utilisateur. Les champs restent modifiables ; la validation « obligatoire si vide » reste.
2. **Photo de profil chauffeur = caméra uniquement** : sur inscription / compléter le profil (`registration_photo_field.dart`, `profile_complete_screen.dart`) et modifier le profil (`edit_profile_screen.dart`, `profile_image.dart`), aucune option galerie/upload ; seule « Prendre une photo » (caméra) reste. Les documents KYC et véhicule (permis, assurance, carte grise, photo véhicule) gardent bien l'upload de fichiers / galerie. Vérifie que l'adaptation des tests existants `test/presentation/auth/registration_photo_test.dart` et `test/core/camera/profile_camera_test.dart` est justifiée (ils visaient la photo de profil) et n'affaiblit pas d'autres vérifications.
3. **Code postal retiré** : champ et validation obligatoire côté client retirés proprement de `profile_complete_screen.dart` et `edit_profile_screen.dart`, et ligne d'affichage retirée de `profile_screen.dart`. « Modifier le profil » doit pouvoir être validé sans code postal. La charge utile API reste rétrocompatible (chaîne vide ou champ omis), sans référence morte ni champ requis restant dans les contrôleurs (`profile_controller.dart`, `profile_complete_controller.dart`).
4. **Boutons « Modifier » et « Supprimer » AVANT l'envoi** : sur les formulaires `driver_verification_body.dart` et `vehicle_verification_body.dart`, dès qu'un fichier est choisi pour un champ `file`, ou qu'une photo de véhicule est choisie, deux boutons visibles « Modifier » (rouvre le choix du fichier) et « Supprimer » (remet le champ à vide). Méthodes `removeFile` / `clearVehicleImage` dans les contrôleurs KYC et véhicule : état remis à vide (`imageFile = null`, valeur sélectionnée vidée) et `update()` appelé. Pas de changement du comportement des dossiers déjà envoyés/validés.
5. **Lien CGU dans les « Règles »** : `ride_rulse_model.dart` lit `url` en `String?` sans planter (absent, null, ou pas une chaîne → null). Le nouveau widget `lib/presentation/components/rule/ride_rule_title.dart` est utilisé dans les DEUX écrans de règles (`vehicle_verification_body.dart` et `vahecle_alrady_veified_widget.dart`). Une règle avec une `url` `http://` ou `https://` est cliquable et s'ouvre via `url_launcher` ; tout autre schéma (`javascript:`, `file:`, `data:`, `intent:`, URL relative, espaces/casse trompeuse) est refusé et la règle reste du texte simple. Règle sans `url` = texte simple comme avant.
- Pour chaque correctif, vérifie aussi que les nouveaux tests le couvrent réellement (qu'ils échoueraient si le correctif était retiré) et ne sont pas triviaux.

## Étape 3 — Périmètre strict
- AUCUN changement dans `ios/`, `android/`, `pubspec.yaml`, `pubspec.lock`, `.github/workflows`.
- Aucun fichier parasite ou temporaire commité sur la branche (`task_done.md`, prompts, rapports, logs, `.orig`, etc.).
- `gitleaks` (ou équivalent disponible sur le runner) sur `origin/main..HEAD`.
- Pas de régression évidente sur les parcours voisins (connexion, inscription, profil, KYC, véhicule).

## Étape 4 — Flutter 3.44.8 : analyze + test (OBLIGATOIRE si possible)
- Vérifie d'abord : `command -v flutter`, `flutter --version`, puis `/opt/flutter/bin/flutter`, `$HOME/flutter/bin/flutter`, `/tmp/flutter/bin/flutter`, `$RUNNER_TEMP/flutter/bin/flutter`, et `ls /opt /usr/local`.
- Si absent : la revue précédente (run lifeos-ci `49926512450`) a obtenu Flutter **3.44.8** en l'installant elle-même hors dépôt. Fais pareil : installe Flutter **3.44.8** (tag exact `3.44.8`, canal stable) hors dépôt, par exemple :
  - `git clone --depth 1 --branch 3.44.8 https://github.com/flutter/flutter.git "$RUNNER_TEMP/flutter"` puis `export PATH="$RUNNER_TEMP/flutter/bin:$PATH"`, ou
  - téléchargement de l'archive stable 3.44.8 depuis `https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/`.
  Ne mets JAMAIS à jour Flutter ni les dépendances (`flutter upgrade` interdit ; pas de changement de `pubspec.lock`).
- Puis, dans le dépôt : `flutter --version` (doit être 3.44.8), `flutter pub get`, `flutter analyze` (doit donner **0 issue**, exit 0), `flutter test` sur TOUTE la suite (donne le nombre exact de tests passés / échoués et la ligne finale « +N ... All tests passed! » ou les échecs).
- Si `flutter pub get` ou l'installation modifie un fichier suivi (ex. `pubspec.lock`), restaure-le et signale-le.
- Si Flutter ne peut vraiment pas être exécuté sur ce runner, écris-le explicitement (commande + erreur réelle) et NE DONNE AUCUN chiffre de tests.

## Étape 5 — Fin
- `git status --porcelain --untracked-files=all` à la fin (doit être vide ; sinon restaure).

## Sortie (`/tmp/task_done.md` ET stdout, rien dans le dépôt)
La PREMIÈRE ligne de `task_done.md` doit être exactement `VERDICT: PASS` ou `VERDICT: FAIL`. Format :

```
VERDICT: PASS|FAIL
HEAD: <sha>
FLUTTER: <version exacte ou "non exécuté : raison">
FICHIERS MODIFIÉS (vs main): <liste>
CONTRÔLES:
- 1 Préremplissage nom/prénom: OK|KO — fichier:ligne + détail
- 2 Photo profil caméra seule: OK|KO — fichier:ligne + détail
- 3 Code postal retiré: OK|KO — fichier:ligne + détail
- 4 Modifier/Supprimer avant envoi: OK|KO — fichier:ligne + détail
- 5 Lien CGU Règles: OK|KO — fichier:ligne + détail
- Périmètre/fichiers parasites/gitleaks: OK|KO — détail
- flutter analyze: OK|KO|NON EXÉCUTÉ — sortie réelle, exit code
- flutter test: OK|KO|NON EXÉCUTÉ — nombre exact passés/échoués, sortie réelle
- git status final: <état>
FINDINGS:
- [BLOQUANT|MOYEN|FAIBLE|INFO] fichier:ligne — description
PREUVE:
- commandes et extraits réels
```

`VERDICT: PASS` seulement si les 5 correctifs sont corrects, le périmètre est propre, ET `flutter analyze` (0 issue) et `flutter test` (tous passés) ont réellement été exécutés avec succès sous Flutter 3.44.8. Si Flutter n'a pas pu tourner, ou si un test échoue, ou si un correctif est incomplet : `VERDICT: FAIL`, avec les correctifs minimaux proposés **sans les appliquer**.
