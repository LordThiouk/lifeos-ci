# Mission : préparer la release 1.1.3+113 de Galass Rider + documenter Shorebird + Codemagic

Dépôt : `LordThiouk/Galass_Rider`. Branche de travail : `release/v1.1.3` (créée depuis `main` @ `d9c27be0`).
Tu travailles UNIQUEMENT sur cette branche. Ne pousse jamais sur `main`, ne fais aucun force push.

## Interdictions
- **Ne pose AUCUN tag git** et **ne crée AUCUNE GitHub Release** dans ce job.
- **N'exécute PAS `scripts/release.ps1`** : il commit, pousse ET pose le tag `vX.Y.Z`.
- Ne lance aucun build Codemagic / Shorebird, ne publie rien sur les stores.
- N'ouvre pas de Pull Request.
- Ne modifie PAS `shorebird.yaml` ni la liste d'assets de `pubspec.yaml` : `test/shorebird_config_test.dart` verrouille leur contenu actuel (dont les clés `flavors` `android-production` / `ios-production` dans `shorebird.yaml`).
- Ne crée pas de `codemagic.yaml` actif (test `test/release/ci_hygiene_test.dart`).
- Ne commite jamais `task_done.md`, de fichier temporaire, de log, ni de SDK Flutter.
- N'affiche, n'écris et ne commite aucun secret.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`. Arrête-toi après deux passes vides.

## État constaté sur main (à revérifier)
- `pubspec.yaml` : `version: 1.1.2+112`
- `lib/environment.dart` : `static const String version = '1.1.2';`
- `CHANGELOG.md` : section `## [Unreleased]` contenant la ligne Shorebird, puis `## [1.1.2] - 2026-12-17`.
- Commits sur `main` depuis le tag `v1.1.2` :
  - PR #57 (merge `6679c6d4`) : retours client du 2026-12-17 — `fix(profile): retire le champ code postal cote Rider`, `fix(home): supprime le scroll vertical imbrique des services`, tests anti-régression associés.
  - PR #58 (merge `d9c27be0`) : ajout de `shorebird.yaml` (déclaré dans les assets `pubspec.yaml`) pour Shorebird OTA.

## Travail à réaliser (suivre strictement `docs/RELEASE.md`)

1. **Bump** `1.1.2+112` → `1.1.3+113` :
   - `docs/RELEASE.md` impose : « SemVer : uniquement via `bump_version.ps1` ». Si `pwsh` est disponible, lance `pwsh -NoProfile -File scripts/bump_version.ps1 patch`. Sinon, fais une édition manuelle strictement équivalente (seule la ligne `version:` de `pubspec.yaml` change).
   - Résultat attendu : `pubspec.yaml` → `version: 1.1.3+113`.
2. **`lib/environment.dart`** → `static const String version = '1.1.3';` (fait par `bump_version.ps1` ; sinon à la main). Vérifie avec `rg -n '1\.1\.2' --glob '!node_modules' --glob '!.git' --glob '!build' --glob '!.dart_tool'` qu'aucun autre endroit lié à la version de l'app n'est resté à `1.1.2` (ignore l'historique de `CHANGELOG.md`).
3. **`CHANGELOG.md`** : crée la section `## [1.1.3] - 2026-12-17` sous une section `## [Unreleased]` conservée mais vidée de ses entrées. Déplace la ligne Shorebird actuellement sous `[Unreleased]` dans la nouvelle section et ajoute les changements depuis `1.1.2`, par exemple :
   ```
   ## [Unreleased]

   ## [1.1.3] - 2026-12-17

   ### Added

   - Shorebird OTA : ajout de `shorebird.yaml` (référencé dans les assets `pubspec.yaml`) pour activer les releases et patchs OTA Shorebird sur Android et iOS (PR #58, merge d9c27be0)
   - Documentation : `docs/RELEASE.md` décrit la chaîne Shorebird + Codemagic (release store vs patch OTA)

   ### Fixed

   - Profil : retrait du champ code postal (PR #57, retours client du 2026-12-17)
   - Accueil : suppression du scroll vertical imbriqué des services (PR #57)

   ### Changed

   - Release 1.1.3+113
   ```
   Vérifie les faits dans `git log v1.1.2..HEAD --oneline` et adapte si besoin. Garde `## [Unreleased]` et `## [1.0.0]` présents (test `test/release/release_docs_static_test.dart`).
4. **`docs/RELEASE.md`** : ajoute une section claire « Shorebird + Codemagic » (sans supprimer les mots-clés existants exigés par les tests : `bump`, `changelog`, `bitrise`, `codemagic`, `pubspec.yaml`, `flutter build`, `tag`, `vX.Y.Z`/`v*`, `release.ps1`) qui documente :
   - `shorebird.yaml` à la racine : `app_id: 2b9f476c-7f7c-48aa-8fb9-2ea719d44574`, déclaré dans `flutter: assets:` de `pubspec.yaml`. Préciser que les clés `flavors` présentes dans `shorebird.yaml` sont verrouillées par `test/shorebird_config_test.dart`, mais que le projet n'a **pas** de flavors Flutter (pas de `productFlavors` Android, un seul scheme Xcode `Runner`, point d'entrée `lib/main.dart`).
   - Flutter épinglé à `3.44.8` (ne pas utiliser `3.50.1`).
   - Codemagic (app `Galass Rider`, configuration dans la console, pas de `codemagic.yaml` actif) : workflow Android (AAB, publication Google Play) + workflow iOS (App Store Connect), mode Shorebird `Release`.
   - **Laisser vides les champs « build arguments » Shorebird Android et iOS** : pas de `--flavor android-production` / `--flavor ios-production` ni de `-t lib/main_prod.dart`. Le 17/12/2026, ces arguments ont fait échouer les builds Codemagic Rider #93 et Driver #61 avec `Scheme "ios-production" not found from repository!`.
   - Distinction : **release store** = bump + tag `vX.Y.Z` (sans `+N`) + GitHub Release → nouveau binaire store construit par Shorebird Release ; **patch OTA Shorebird** = `shorebird patch` pour un correctif Dart uniquement, sans changement natif (plugins, `AndroidManifest.xml`, `Info.plist`, assets natifs, version) et rattaché à une release Shorebird déjà publiée sur les stores.
   - Mettre à jour `docs/CODEMAPS/ci.md` (codemap CI & version) pour mentionner cette chaîne Shorebird + Codemagic et la règle des arguments vides.
5. **Vérification avec Flutter `3.44.8`** (JAMAIS `3.50.1`) :
   - Vérifie `flutter --version`. Si ce n'est pas `3.44.8`, installe Flutter `3.44.8` dans `/tmp/flutter-sdk` (hors du dépôt), par exemple `git clone --depth 1 --branch 3.44.8 https://github.com/flutter/flutter.git /tmp/flutter-sdk`, et utilise `/tmp/flutter-sdk/bin/flutter`.
   - `flutter pub get`
   - `flutter test test/unit/version_sync_test.dart test/release/ test/unit/release_hygiene_test.dart test/shorebird_config_test.dart`
   - `flutter analyze`
   - Tout doit passer. Si un test échoue à cause de ta modification, corrige ta modification (pas le test), sauf justification écrite dans `task_done.md`.
6. **Commit et push** sur `release/v1.1.3` : un commit `wip: ...` après chaque sous-étape terminée (bump, changelog, docs) et un commit final. `git add` seulement les fichiers voulus ; vérifie `git status` et `git diff --cached --name-only` avant chaque commit pour exclure `task_done.md`, `/tmp` et tout fichier temporaire. Pousse sur `origin release/v1.1.3`.
7. **`task_done.md`** à la racine (NON commité) avec les preuves exactes : fichiers modifiés, commandes exécutées et leur sortie réelle (résumé des tests : nombre de tests passés, résultat de `flutter analyze`, version Flutter utilisée), SHA du commit final poussé. N'invente aucun résultat : si une commande n'a pas été lancée, écris-le.

Ne pose pas de tag et ne crée pas de GitHub Release. Termine en écrivant `task_done.md`.
