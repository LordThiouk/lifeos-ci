# Revue pré-merge + nettoyage : Galass Rider PR #59 (release 1.1.3+113)

Dépôt : `LordThiouk/Galass_Rider`. Branche de travail : `release/v1.1.3` (PR #59 vers `main`).
Tu travailles UNIQUEMENT sur cette branche. Ne pousse jamais sur `main`, ne fais aucun force push, ne fusionne rien.

## Interdictions
- Ne pose AUCUN tag git et ne crée AUCUNE GitHub Release.
- N'exécute pas `scripts/release.ps1` (il pose le tag).
- Ne lance aucun build Codemagic / Shorebird, ne publie rien.
- Ne modifie PAS `shorebird.yaml` ni les assets de `pubspec.yaml` (`test/shorebird_config_test.dart` les verrouille).
- Ne crée pas de `codemagic.yaml` actif.
- Ne commite jamais `task_done.md` ni aucun fichier temporaire, log ou SDK Flutter.
- N'affiche, n'écris et ne commite aucun secret.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`. Arrête-toi après deux passes vides.
- Le push sur `release/v1.1.3` est autorisé pour ce job (nettoyage et petites corrections uniquement).

## 1. Nettoyage dès le début
- `git fetch origin` puis vérifie : `git ls-files --error-unmatch task_done.md`.
- Si `task_done.md` est suivi dans git (constaté : il est présent dans la PR #59, +31 lignes), exécute :
  `git rm -f task_done.md && git commit -m "chore(release): remove stray task_done.md" && git push origin release/v1.1.3`
- À la fin, NE ré-ajoute PAS `task_done.md` dans git : laisse-le uniquement en fichier local non suivi, pour signaler la fin au harnais `task.yml`.

## 2. Relecture du diff
- `git diff origin/main...HEAD --stat` puis relis tout le diff : `git diff origin/main...HEAD`.
- Vérifie :
  - `pubspec.yaml` : `version: 1.1.3+113`.
  - `lib/environment.dart` : `static const String version = '1.1.3';`.
  - `CHANGELOG.md` : section `## [1.1.3] - 2026-12-17` avec les changements depuis `1.1.2` (PR #57 retours client : code postal retiré du profil, scroll imbriqué de l'accueil supprimé ; PR #58 Shorebird), section `## [Unreleased]` conservée.
  - `docs/RELEASE.md` et `docs/CODEMAPS/ci.md` : procédure Shorebird + Codemagic exacte :
    - Flutter `3.44.8` (pas `3.50.1`) ;
    - champs Shorebird Android/iOS « build arguments » vides dans Codemagic, pas de `--flavor` ni `-t lib/main_prod.dart` ;
    - `shorebird.yaml` conservé tel quel ;
    - tag `vX.Y.Z` sans `+N` ;
    - distinction release store vs patch OTA Shorebird (patch = correctif Dart sans changement natif).
  - Aucun fichier temporaire ou indésirable (`task_done.md`, logs, SDK) ni secret dans le diff.

## 3. Tests avec Flutter 3.44.8
- Vérifie `flutter --version`. Si ce n'est pas `3.44.8`, installe-le dans `/tmp/flutter-sdk` (hors dépôt), par exemple `git clone --depth 1 --branch 3.44.8 https://github.com/flutter/flutter.git /tmp/flutter-sdk`. JAMAIS `3.50.1`.
- `flutter --version`
- `flutter pub get`
- `flutter test test/unit/version_sync_test.dart test/release/ test/shorebird_config_test.dart`
- `flutter analyze lib/environment.dart test/unit/version_sync_test.dart test/shorebird_config_test.dart`
- Note les sorties exactes (nombre de tests, résultat analyze).

## 4. Corrections
- Si une petite correction est nécessaire dans les docs, le CHANGELOG ou la version pour que tout passe et soit conforme, fais-la, commite proprement et pousse sur `release/v1.1.3`. Ne corrige pas un test pour le faire passer.
- Avant chaque commit : `git status` et `git diff --cached --name-only` pour exclure `task_done.md` et tout fichier temporaire.
- Ne pose jamais de tag ni ne crée de release.

## 5. Rapport final
Écris le rapport dans le fichier local NON commité `task_done.md` à la racine, avec :
- un verdict clair : `APPROVE` ou `CHANGES_REQUESTED` ;
- la liste exacte des fichiers modifiés sur la branche : `git diff --name-only origin/main...HEAD` (après nettoyage) ;
- les sorties exactes des commandes exécutées (version Flutter, tests, analyze) ;
- les corrections éventuelles et le SHA final poussé.
N'invente aucun résultat. Si une commande n'a pas été lancée, écris-le.
