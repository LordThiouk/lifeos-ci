# Revue pré-merge + nettoyage : Galass Driver PR #27 (release 1.2.3+64)

Dépôt : `LordThiouk/Galass_Driver`. Branche de travail : `release/v1.2.3-64` (PR #27 vers `main`). Le nom de branche contient `-64`, mais la version de l'app reste `1.2.3+64`.
Tu travailles UNIQUEMENT sur cette branche. Ne pousse jamais sur `main`, ne fais aucun force push, ne fusionne rien.

## Interdictions
- Ne pose AUCUN tag git et ne crée AUCUNE GitHub Release.
- N'exécute pas `dart run tool/release.dart` (il commit, pose le tag et pousse).
- Ne lance aucun build Codemagic / Shorebird / Fastlane, ne publie rien.
- Ne modifie PAS `shorebird.yaml` ni les assets de `pubspec.yaml` (`test/shorebird_config_test.dart` les verrouille).
- Ne recrée pas `codemagic.yaml` ni `bitrise.yml`.
- Ne commite jamais `task_done.md`, `tool/pubspec.lock`, ni aucun fichier temporaire, log ou SDK Flutter.
- N'affiche, n'écris et ne commite aucun secret.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`. Arrête-toi après deux passes vides.
- Le push sur `release/v1.2.3-64` est autorisé pour ce job (nettoyage et petites corrections uniquement).

## 1. Nettoyage dès le début
- `git fetch origin`.
- Si `tool/pubspec.lock` est suivi dans git (constaté : présent dans la PR #27, +389 lignes, absent de `main`), exécute `git rm -f tool/pubspec.lock`.
- Si `task_done.md` est suivi dans git, exécute `git rm -f task_done.md`.
- Puis, si au moins un des deux a été retiré : `git commit -m "chore(release): remove stray tool/pubspec.lock" && git push origin release/v1.2.3-64`.
- Après les tests, vérifie `git status` : ne laisse pas et ne commite pas `tool/pubspec.lock` ni `task_done.md`. Si `tool/pubspec.lock` réapparaît non suivi, ne l'ajoute pas ; s'il redevient suivi, retire-le de nouveau avec `git rm --cached`.

## 2. Relecture du diff
- `git diff origin/main...HEAD --stat` puis relis tout le diff : `git diff origin/main...HEAD`.
- Vérifie :
  - `pubspec.yaml` : `version: 1.2.3+64`.
  - `CHANGELOG.md` : section `## [1.2.3+64] - 2026-12-17` avec les changements depuis `1.2.2+63` (PR #24 retours client, PR #25 liens CGU / politique de confidentialité et `<queries>` Android / `LSApplicationQueriesSchemes` iOS, PR #26 Shorebird).
  - `docs/release.md` et `docs/CODEMAPS/integrations.md` : procédure Shorebird + Codemagic exacte :
    - Flutter `3.44.8` (pas `3.50.1`) ;
    - champs Shorebird Android/iOS « build arguments » vides dans Codemagic, pas de `--flavor` ni `-t lib/main_prod.dart` ;
    - `shorebird.yaml` conservé tel quel ;
    - tag miroir `vX.Y.Z+N` égal à la version exacte du pubspec ;
    - distinction release store vs patch OTA Shorebird.
  - Aucun fichier temporaire ou indésirable (`tool/pubspec.lock`, `task_done.md`, logs, SDK) ni secret dans le diff.

## 3. Tests avec Flutter 3.44.8
- Vérifie `flutter --version`. Si ce n'est pas `3.44.8`, installe-le dans `/tmp/flutter-sdk` (hors dépôt), par exemple `git clone --depth 1 --branch 3.44.8 https://github.com/flutter/flutter.git /tmp/flutter-sdk`. JAMAIS `3.50.1`.
- `flutter --version`
- `flutter pub get`
- `dart run tool/bump_version.dart --check`
- `flutter test test/shorebird_config_test.dart test/tool/` (après le test, vérifie `git status` pour ne pas laisser ni commiter `tool/pubspec.lock`)
- `flutter analyze test/shorebird_config_test.dart tool/bump_version.dart`
- Note les sorties exactes.

## 4. Corrections
- Si une petite correction est nécessaire dans les docs, le CHANGELOG ou la version pour que tout passe et soit conforme, fais-la, commite proprement et pousse sur `release/v1.2.3-64`. Ne corrige pas un test pour le faire passer.
- Avant chaque commit : `git status` et `git diff --cached --name-only` pour exclure `task_done.md`, `tool/pubspec.lock` et tout fichier temporaire.
- Ne pose jamais de tag ni ne crée de release.

## 5. Rapport final
Écris le rapport dans le fichier local NON commité `task_done.md` à la racine (ne l'ajoute pas à git), avec :
- un verdict clair : `APPROVE` ou `CHANGES_REQUESTED` ;
- la liste exacte des fichiers modifiés sur la branche : `git diff --name-only origin/main...HEAD` (après nettoyage) ;
- les sorties exactes des commandes exécutées (version Flutter, `--check`, tests, analyze) ;
- les corrections éventuelles et le SHA final poussé.
N'invente aucun résultat. Si une commande n'a pas été lancée, écris-le.
