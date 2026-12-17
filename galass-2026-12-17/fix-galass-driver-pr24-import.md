# Correctif ciblé — Galass_Driver PR #24 (branche fix/client-feedback-2026-12-17)

Dépôt : `LordThiouk/Galass_Driver`, branche `fix/client-feedback-2026-12-17` (jamais main). Travaille sur cette branche uniquement.
La revue précédente (run lifeos-ci 50079750966) a validé les 5 correctifs et trouvé 670/671 tests passés. UN seul bloquant : un import relatif cassé dans un nouveau test.

## Règles absolues
- Périmètre strict : ne touche PAS à `ios/`, `android/`, `pubspec.yaml`, `pubspec.lock`, `.github/workflows`. Aucun autre changement que ceux listés ci-dessous.
- N'installe jamais Flutter ni rien d'autre DANS le dépôt. Temporaires et SDK hors dépôt (`/tmp`).
- N'affiche aucun secret. N'invente JAMAIS un résultat : si une commande n'a pas tourné ou a échoué, écris la sortie réelle.
- Recherches : exclus `.git`, `build`, `.dart_tool`, `ios/Pods` de tout `rg`/`grep`/`find` ; arrête-toi après deux passes vides.
- Commit `wip: <étape>` après chaque sous-étape terminée. Reste sous ~25 minutes : installe Flutter en arrière-plan dès le début.

## Étape 0 — Flutter en arrière-plan
Installe Flutter **3.44.8** (stable) hors dépôt :
```
mkdir -p /tmp/flutter-sdk && cd /tmp && curl -sSLo flutter_linux_3.44.8-stable.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.44.8-stable.tar.xz && tar -xf flutter_linux_3.44.8-stable.tar.xz -C /tmp/flutter-sdk --strip-components=0
export PATH="/tmp/flutter-sdk/flutter/bin:$PATH"
```
(ajuste le chemin si l'archive extrait dans `/tmp/flutter-sdk/flutter`). Jamais `flutter upgrade`. Si `/opt/flutter` ou un autre Flutter 3.44.8 existe déjà, utilise-le.

## Étape 1 — Corriger l'import (obligatoire)
Dans `test/data/controller/account/profile_complete_prefill_test.dart` ligne 12 :
remplacer `import '../../helpers/recording_api_client.dart';`
par `import '../../../helpers/recording_api_client.dart';`
(le fichier visé est `test/helpers/recording_api_client.dart`). Ne change rien d'autre dans ce fichier. Commit `wip: fix prefill test import`.

## Étape 2 — Champs morts signalés (conditionnel)
La revue a signalé `zipCodeController` et `zipCodeFocusNode` comme possiblement morts dans `lib/data/controller/account/profile_complete_controller.dart` et `lib/data/controller/account/profile_controller.dart`.
Pour chacun : `grep -rn "zipCodeController\|zipCodeFocusNode" lib test` (en excluant les dossiers générés). Supprime-les SEULEMENT si les références restantes sont uniquement leur déclaration/initialisation/dispose dans le contrôleur lui-même et qu'aucun écran, test ou autre fichier ne les utilise. S'il reste la moindre référence ailleurs, NE LES SUPPRIME PAS et note-le. Si tu les supprimes, commit `wip: remove dead zip code fields`.

## Étape 3 — Vérification Flutter 3.44.8
Dans le dépôt : `flutter --version` (doit être 3.44.8), `flutter pub get`, `flutter analyze`, puis `flutter test` (toute la suite).
- `flutter analyze` : 0 erreur sur tous les fichiers modifiés/ajoutés (signale tout warning ou info).
- `flutter test` : TOUS les tests (671 ou plus) doivent passer, 0 échec. Si un test échoue, corrige uniquement la cause dans le périmètre autorisé, relance, et décris ce que tu as fait.
- Si `flutter pub get` modifie un fichier suivi (ex. `pubspec.lock`), restaure-le avec `git checkout -- <fichier>`.

## Étape 4 — Commit et push
- `git status --porcelain` : vérifie qu'aucun fichier hors périmètre n'est modifié et qu'aucun fichier parasite (task_done.md, logs, SDK) n'est suivi.
- Si disponible, `gitleaks detect` sur la branche avant le push.
- Commit final propre sur `fix/client-feedback-2026-12-17` et push sur cette même branche (jamais main, jamais force push).

## Sortie (`/tmp/task_done.md` ET stdout ; ne committe PAS task_done.md)
```
RESULT: OK|KO
HEAD: <sha poussé>
IMPORT: <ligne 12 avant/après>
CHAMPS MORTS: <supprimés ou conservés + sortie grep>
FLUTTER: <version exacte>
flutter analyze: <sortie réelle, nombre d'issues, exit code>
flutter test: <nombre exact passés/échoués + ligne finale réelle>
git status --porcelain: <sortie réelle>
```
