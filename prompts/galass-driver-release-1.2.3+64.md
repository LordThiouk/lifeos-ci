# Mission : préparer la release 1.2.3+64 de Galass Driver + documenter Shorebird + Codemagic

Dépôt : `LordThiouk/Galass_Driver`. Branche de travail : `release/v1.2.3+64` (créée depuis `main` @ `49d9e6c1`).
Tu travailles UNIQUEMENT sur cette branche. Ne pousse jamais sur `main`, ne fais aucun force push.

## Interdictions
- **Ne pose AUCUN tag git** et **ne crée AUCUNE GitHub Release** dans ce job.
- **N'exécute PAS `dart run tool/release.dart`** : il commit, pose le tag `vX.Y.Z+B` et pousse.
- Ne lance aucun build Codemagic / Shorebird / Fastlane, ne publie rien sur les stores.
- N'ouvre pas de Pull Request.
- Ne modifie PAS `shorebird.yaml` ni la liste d'assets de `pubspec.yaml` : `test/shorebird_config_test.dart` verrouille leur contenu actuel (dont les clés `flavors` `android-production` / `ios-production` dans `shorebird.yaml`).
- Ne recrée pas `codemagic.yaml` ni `bitrise.yml` dans le dépôt.
- Ne commite jamais `task_done.md`, de fichier temporaire, de log, ni de SDK Flutter.
- N'affiche, n'écris et ne commite aucun secret.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`. Arrête-toi après deux passes vides.

## État constaté sur main (à revérifier)
- `pubspec.yaml` : `version: 1.2.2+63`
- `CHANGELOG.md` (en anglais) : section `## [Unreleased]` contenant la note Shorebird, puis `## [1.2.2+63] - 2026-12-17`. Les sections sont au format `## [X.Y.Z+B] - YYYY-MM-DD`.
- `tool/bump_version.dart` est un wrapper de `tool/lib/bump_cli.dart` : `patch` incrémente le patch et le build (1.2.2+63 → 1.2.3+64) et n'écrit que `pubspec.yaml` ; `--check` valide seulement le format de version du pubspec (exit 0 si OK). Il ne lit pas le CHANGELOG.
- C'est `tool/release.dart` qui exige une section `## [X.Y.Z+B]` pour la version suivante (regex `^##\s*\[X\.Y\.Z\+B\]`), d'où l'ordre de `docs/release.md` : CHANGELOG d'abord, puis bump.
- Commits sur `main` depuis le tag `v1.2.2+63` :
  - PR #24 (merge `0d5b7578`) : `fix(driver): address client feedback of 2026-12-17`.
  - PR #25 (merge `b03cdf02`) : `fix(driver): open CGU/privacy links reliably on Android 11+ and iOS` — liens CGU / politique de confidentialité cliquables, `<queries>` http/https dans `AndroidManifest.xml`, `LSApplicationQueriesSchemes` dans `Info.plist`.
  - PR #26 (merge `49d9e6c1`) : ajout de `shorebird.yaml` (déclaré dans les assets `pubspec.yaml`) pour Shorebird OTA.

## Travail à réaliser (suivre strictement `docs/release.md` et `tool/bump_version.dart`)

1. **`CHANGELOG.md` d'abord** : ajoute la section `## [1.2.3+64] - 2026-12-17` sous une section `## [Unreleased]` conservée mais vidée. Déplace la note Shorebird de `[Unreleased]` dans la nouvelle section et résume les changements depuis `1.2.2+63`, dans le style anglais existant, par exemple :
   ```
   ## [1.2.3+64] - 2026-12-17

   Client feedback fixes; CGU/privacy links open reliably; Shorebird OTA configuration.

   ### Added

   - Add `shorebird.yaml` (declared in `pubspec.yaml` assets) to enable
     Shorebird OTA releases and patches on Android and iOS. Merged in PR #26
     (`49d9e6c1`).
   - Document the Shorebird + Codemagic release chain in `docs/release.md`.

   ### Fixed

   - CGU / privacy policy links are clickable and open in the external browser;
     Android `<queries>` for http/https (`AndroidManifest.xml`) and iOS
     `LSApplicationQueriesSchemes` (`Info.plist`) allow external links on
     Android 11+ and iOS. Merged in PR #25 (`b03cdf02`).
   - Client feedback of 2026-12-17. Merged in PR #24 (`0d5b7578`).
   ```
   Vérifie les faits (notamment le contenu exact de la PR #24) avec `git log v1.2.2+63..HEAD --oneline` et `git show --stat`, et adapte. Le titre doit être exactement `## [1.2.3+64]` suivi de ` - 2026-12-17`.
2. **Bump** : `dart run tool/bump_version.dart patch` (prévoir d'abord `dart pub get` dans `tool/` si nécessaire, car la logique vit dans le package `tool/`), puis `dart run tool/bump_version.dart --check` (exit 0 attendu) et `dart run tool/bump_version.dart --print` qui doit afficher `1.2.3+64`. Résultat attendu dans `pubspec.yaml` : `version: 1.2.3+64`.
3. **`docs/release.md`** : ajoute une section claire « Shorebird + Codemagic » sans contredire les règles existantes (pubspec = SoT, tag miroir `vX.Y.Z+B`, Start build manuel, pas de `codemagic.yaml`) qui documente :
   - `shorebird.yaml` à la racine : `app_id: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93`, déclaré dans `flutter: assets:` de `pubspec.yaml`. Préciser que les clés `flavors` présentes dans `shorebird.yaml` sont verrouillées par `test/shorebird_config_test.dart`, mais que le projet n'a **pas** de flavors Flutter (pas de `productFlavors` Android, un seul scheme Xcode `Runner`, point d'entrée `lib/main.dart`).
   - Flutter épinglé à `3.44.8` (ne pas utiliser `3.50.1`).
   - Codemagic (app `Galass_Driver`, configuration dans la console) : workflow Android + workflow iOS, mode Shorebird `Release`.
   - **Laisser vides les champs « build arguments » Shorebird Android et iOS** : pas de `--flavor android-production` / `--flavor ios-production` ni de `-t lib/main_prod.dart`. Le 17/12/2026, ces arguments ont fait échouer les builds Codemagic Rider #93 et Driver #61 avec `Scheme "ios-production" not found from repository!`.
   - Distinction : **release store** = bump + tag miroir `vX.Y.Z+N` égal à la version exacte de `pubspec.yaml` + GitHub Release → nouveau binaire store construit par Shorebird Release ; **patch OTA Shorebird** = `shorebird patch` pour un correctif Dart uniquement, sans changement natif (plugins, `AndroidManifest.xml`, `Info.plist`, assets natifs, version) et rattaché à une release Shorebird déjà publiée sur les stores. Note : la PR #25 modifie des fichiers natifs, donc elle ne peut pas partir en patch OTA.
   - Mettre à jour `docs/CODEMAPS/integrations.md` (section « CI / version ») pour mentionner cette chaîne et la règle des arguments vides.
4. **Vérification avec Flutter `3.44.8`** (JAMAIS `3.50.1`) :
   - Vérifie `flutter --version`. Si ce n'est pas `3.44.8`, installe Flutter `3.44.8` dans `/tmp/flutter-sdk` (hors du dépôt), par exemple `git clone --depth 1 --branch 3.44.8 https://github.com/flutter/flutter.git /tmp/flutter-sdk`, et utilise `/tmp/flutter-sdk/bin/flutter`.
   - `flutter pub get`
   - `dart run tool/bump_version.dart --check`
   - `flutter test test/shorebird_config_test.dart test/tool/`
   - `flutter analyze`
   - Tout doit passer. Si un test échoue à cause de ta modification, corrige ta modification (pas le test), sauf justification écrite dans `task_done.md`.
5. **Commit et push** sur `release/v1.2.3+64` : un commit `wip: ...` après chaque sous-étape terminée (changelog, bump, docs) et un commit final. `git add` seulement les fichiers voulus ; vérifie `git status` et `git diff --cached --name-only` avant chaque commit pour exclure `task_done.md`, `/tmp` et tout fichier temporaire. Pousse sur `origin release/v1.2.3+64`.
6. **`task_done.md`** à la racine (NON commité) avec les preuves exactes : fichiers modifiés, commandes exécutées et leur sortie réelle (sortie de `--check` et `--print`, résumé des tests, résultat de `flutter analyze`, version Flutter utilisée), SHA du commit final poussé. N'invente aucun résultat : si une commande n'a pas été lancée, écris-le.

Ne pose pas de tag et ne crée pas de GitHub Release. Termine en écrivant `task_done.md`.
