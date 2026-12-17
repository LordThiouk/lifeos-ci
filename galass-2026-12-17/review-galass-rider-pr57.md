# Revue avant fusion — Galass_Rider PR #57 (retours client du 17/12/2026)

Dépôt : `LordThiouk/Galass_Rider`. PR #57 : `origin/main...HEAD`, branche `fix/client-feedback-2026-12-17`. HEAD attendu : `92c14589` (vérifie le SHA réel avec `git rev-parse HEAD` et signale s'il diffère).
Cette revue est **strictement en lecture seule** et fondée sur des preuves réelles (sorties de commandes).

## Règles absolues
- **LECTURE SEULE** : ne modifie AUCUN fichier suivi du dépôt et ne crée aucun fichier dans le dépôt. Toute installation ou copie temporaire se fait HORS du dépôt (`/tmp`, `$RUNNER_TEMP`).
- Aucun commit, aucun push, aucun merge, aucun commentaire, aucun changement d'état de la PR.
- N'affiche aucun secret.
- N'invente JAMAIS un résultat : si une commande n'a pas tourné ou a échoué, dis-le explicitement avec la sortie réelle.
- Le fichier `task_done.md` commité sur la branche est une affirmation du job précédent, pas une preuve : vérifie tout toi-même.
- Recherches : exclus `.git`, `build`, `.dart_tool`, `ios/Pods`, `node_modules`, `dist` et dossiers générés de tout `rg`/`grep`/`find` ; arrête-toi après deux passes vides.
- Reste sous ~25 minutes. Gère ton temps : lance l'installation de Flutter tôt, en arrière-plan, pendant que tu lis le diff.

## Étape 1 — Base de comparaison
- `git rev-parse HEAD`, `git fetch origin main` (s'il échoue faute d'identifiants, utilise `origin/main` local et donne son SHA), `git log --oneline origin/main..HEAD`, `git diff --stat origin/main...HEAD`, `git diff --name-status origin/main...HEAD`.
- Fichiers vus via l'API au 17/12/2026 (8) : `lib/presentation/screens/auth/profile_complete/profile_complete_screen.dart`, `lib/presentation/screens/edit_profile/edit_profile_screen.dart`, `lib/presentation/screens/home/section/ride_service_section.dart`, `lib/presentation/screens/home/section/ride_create_form.dart`, `task_done.md` (ajouté), `test/presentation/screens/auth/profile_complete/profile_complete_zip_removed_test.dart`, `test/presentation/screens/edit_profile/edit_profile_zip_removed_test.dart`, `test/presentation/screens/home/home_scroll_find_driver_test.dart`. Tout autre fichier = à signaler.

## Étape 2 — Vérifier le diff ligne par ligne (`git diff origin/main...HEAD`)
1. **Code postal retiré** de `profile_complete_screen.dart` et `edit_profile_screen.dart` : champ, contrôleur, validateur et FocusNode retirés proprement ; chaîne de focus correcte (le champ précédent passe au suivant, le dernier champ garde `TextInputAction.done`) ; charge utile API rétrocompatible (le backend ne l'exige pas ; chaîne vide ou champ omis) ; aucune référence morte à `zip`/`postal`/`zipCodeController` dans les contrôleurs ou ailleurs (`rg -n -i 'zip|postal' lib --glob '!**/build/**'`). « Modifier le profil » et « Compléter le profil » doivent pouvoir être validés sans code postal.
2. **Scroll vertical imbriqué supprimé** dans `ride_service_section.dart` : `ListView.builder` avec `shrinkWrap: true` et `physics: const NeverScrollableScrollPhysics()`, plus de `ConstrainedBox(maxHeight: 500)` ni de `BouncingScrollPhysics` sur cette liste, pour que la page d'accueil défile d'un seul bloc et que le bouton « Trouver un chauffeur » soit facilement atteignable sur mobile. Vérifie que la sélection d'un service (tap → `selectService`) est inchangée et qu'aucun autre scroll ou widget voisin n'est cassé.
3. **Changement supplémentaire du commit `9cc4a7d0`** (`ride_create_form.dart`, correctif de débordement de la ligne « moyen de paiement » : la Row gauche passe dans un `Expanded` et le texte a un `Expanded` + ellipsis) : évalue s'il est sûr et bénéfique (pas de changement de logique, pas de risque de `Expanded` dans un parent non borné, motif déjà utilisé ailleurs) ou hors périmètre / risqué. Donne un avis argumenté avec fichier:ligne.
- Pour chaque correctif, vérifie aussi que les nouveaux tests le couvrent réellement (ils échoueraient si le correctif était retiré) et ne sont pas triviaux ; vérifie qu'ils compilent (imports nécessaires, ex. `package:flutter/material.dart` pour `FocusNode`/`TextInputAction`).

## Étape 3 — Périmètre strict
- AUCUN changement dans `ios/`, `android/`, `pubspec.yaml`, `pubspec.lock`, la logique multi-stops, `.github/workflows`.
- Fichiers parasites ou temporaires commités sur la branche (`task_done.md`, prompts, rapports, logs, `.orig`, images, etc.) : liste-les. `task_done.md` est présent : c'est un fichier de compte rendu de run à retirer avant fusion (règle du projet) ; classe-le comme point à nettoyer avant merge.
- `gitleaks` (installé sur le runner) : `gitleaks detect --source . --log-opts="origin/main..HEAD" --redact` (ou équivalent) ; rapporte le résultat réel.
- Pas de régression évidente sur les parcours voisins (accueil, création de course, profil).

## Étape 4 — Flutter 3.44.8 : analyze + test (OBLIGATOIRE)
- Vérifie d'abord : `command -v flutter`, `flutter --version`, `/opt/flutter/bin/flutter`, `$HOME/flutter/bin/flutter`.
- Si absent ou version différente : installe Flutter **3.44.8** hors dépôt dans `/tmp/flutter-sdk` :
  `curl -sSfL -o /tmp/flutter_linux_3.44.8-stable.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.44.8-stable.tar.xz && mkdir -p /tmp/flutter-sdk && tar -xJf /tmp/flutter_linux_3.44.8-stable.tar.xz -C /tmp/flutter-sdk && export PATH="/tmp/flutter-sdk/flutter/bin:$PATH"`
  (si `/tmp/flutter-sdk` contient déjà le SDK, réutilise-le). Si tu ne peux pas écrire dans `/tmp/flutter-sdk`, utilise `$RUNNER_TEMP/flutter-sdk`.
  Ne mets JAMAIS à jour Flutter ni les dépendances (`flutter upgrade` interdit ; pas de changement de `pubspec.lock`).
- Puis, dans le dépôt : `flutter --version` (doit être 3.44.8), `flutter pub get`, `flutter analyze` (donne le nombre exact d'issues et distingue erreurs / warnings / infos ; cite les lignes concernant les fichiers de la PR), `flutter test` sur TOUTE la suite, y compris les tests golden s'il y en a (donne le nombre exact de tests passés / échoués et la ligne finale « +N ... All tests passed! » ou les échecs avec lignes d'erreur exactes fichier:ligne).
- Si `flutter pub get` ou l'exécution modifie un fichier suivi (ex. `pubspec.lock`, goldens), signale-le, puis restaure-le (`git checkout -- <fichier>`) uniquement pour laisser l'arbre propre.
- Si Flutter ne peut vraiment pas être exécuté sur ce runner, écris-le explicitement (commande + erreur réelle) et NE DONNE AUCUN chiffre de tests.

## Étape 5 — Fin
- `git status --porcelain --untracked-files=all` à la fin (doit être vide ; sinon restaure).

## Sortie (`/tmp/task_done.md` ET stdout, rien dans le dépôt)
La PREMIÈRE ligne de `/tmp/task_done.md` doit être exactement `VERDICT: PASS` ou `VERDICT: FAIL`.
`VERDICT: PASS` UNIQUEMENT si 0 bloquant, `flutter analyze` a 0 erreur sur les fichiers de la PR, et TOUS les `flutter test` passent. Sinon `VERDICT: FAIL` avec les bloquants exacts en `fichier:ligne`.

Format :

```
VERDICT: PASS|FAIL
HEAD: <sha>
FLUTTER: <version exacte ou "non exécuté : raison">
FICHIERS MODIFIÉS (vs main): <liste>
CONTRÔLES:
- 1 Code postal retiré: OK|KO — fichier:ligne + détail
- 2 Scroll imbriqué supprimé: OK|KO — fichier:ligne + détail
- 3 ride_create_form.dart (9cc4a7d0): SÛR/BÉNÉFIQUE|HORS PÉRIMÈTRE/RISQUÉ — fichier:ligne + détail
- Tests nouveaux pertinents et compilables: OK|KO — détail
- Périmètre/fichiers parasites/gitleaks: OK|KO — détail
- flutter analyze: OK|KO|NON EXÉCUTÉ — sortie réelle, exit code
- flutter test: OK|KO|NON EXÉCUTÉ — nombre exact passés/échoués, sortie réelle
- git status final: <état>
FINDINGS:
- [BLOQUANT|MOYEN|FAIBLE|INFO] fichier:ligne — description
PREUVE:
- commandes et extraits réels
```

Si un test échoue ou si un correctif est incomplet : `VERDICT: FAIL`, avec les correctifs minimaux proposés **sans les appliquer**.
