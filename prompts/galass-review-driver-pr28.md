# Revue pré-merge (lecture seule) : Galass Driver PR #28 — Fastlane + Shorebird

Dépôt cible : `LordThiouk/Galass_Driver`. Branche de revue : `review/fastlane-shorebird-pr28` (copie de `feat/fastlane-shorebird-ci`, tête attendue `58b4e861`). PR #28 vers `main`.
Dépôt extra en lecture seule : `LordThiouk/Galass_Rider` dans `extra/Galass_Rider` (pour la cohérence avec Rider PR #60 ; lis-y `origin/feat/fastlane-shorebird-ci`, ex. `git -C extra/Galass_Rider show origin/feat/fastlane-shorebird-ci:fastlane/Fastfile`).

## Règles strictes (lecture seule)
- **Revue en lecture seule.** Ne modifie, ne crée et ne supprime **aucun** fichier du dépôt cible (ni des dépôts extra). Aucun `git commit`, aucun `git push`, aucun tag, aucune release, aucun build Codemagic / Shorebird / Fastlane réel, aucune publication.
- Tu es sur une **branche de revue dédiée** (`review/fastlane-shorebird-pr28`), copie exacte de la branche de la PR (`feat/fastlane-shorebird-ci`). Ne touche jamais à la branche de la PR ni à `main`.
- **Rapport final :** écris-le **uniquement dans `/tmp/task_done.md`** (hors du dépôt), puis arrête-toi immédiatement. **N'écris jamais `task_done.md` à la racine du dépôt** : le workflow committe et pousse tout fichier non suivi laissé dans le dépôt.
- N'utilise pas `gh`, `ssh` ni `scp`. N'affiche, n'écris et ne commite aucun secret.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor`. Arrête-toi après deux passes vides.
- **N'invente aucun résultat.** Si une commande n'a pas pu être lancée, écris-le explicitement avec la raison.

## 1. Diff contre main
- `git fetch origin main` puis `git rev-parse HEAD`, `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`.
- Fichiers attendus (et seulement ceux-là) : `fastlane/Fastfile`, `test/fastlane_shorebird_test.dart`, `CHANGELOG.md`, `docs/CODEMAPS/integrations.md`, `docs/release.md`. Signale tout autre fichier (ex. `tool/pubspec.lock`).

## 2. Vérifications obligatoires (exécute-les RÉELLEMENT et recopie la sortie brute)
1. `ruby -c fastlane/Fastfile` (si `ruby` absent, dis-le).
2. `flutter --version` puis `flutter pub get` et `flutter test test/fastlane_shorebird_test.dart`. Si `flutter` est absent ou n'est pas en `3.44.x`, tu peux installer Flutter `3.44.9` dans `/tmp/flutter-sdk` (hors dépôt) ; **jamais `3.50.1`**. Si `flutter` reste indisponible, dis-le explicitement sans inventer le résultat et vérifie le fichier de test statiquement. Après le test, vérifie `git status --porcelain` (ne laisse aucun fichier généré).
3. Fichiers parasites et secrets : `git diff --name-only origin/main...HEAD`, `git status --porcelain`, recherche de `task_done.md`, `tool/pubspec.lock` et de secrets en dur dans le diff.
4. Versions et comportement :
   - `3.50.1` n'apparaît nulle part dans le diff ;
   - Shorebird utilise bien `3.44.9` par défaut ;
   - `USE_SHOREBIRD` active proprement `shorebird release` sans casser les lanes existantes (`internal`, `alpha`, `beta`, `release`, `submit_review`) ; note la valeur exacte attendue (`1` ou `true`) ;
   - vérifie s'il existe d'autres drapeaux de version Flutter passés à `shorebird release` (ex. `flutter_version_flags`) qui pourraient entrer en conflit avec `--flutter-version` ;
   - signature iOS alignée sur Match ;
   - cohérence avec Rider PR #60 (valeur de `USE_SHOREBIRD`, version Flutter par défaut, comportement des lanes, artefacts AAB/IPA) ;
   - règle hors ISA respectée : ligne `CHANGELOG.md` (quoi, pourquoi, PR), mise à jour `docs/CODEMAPS/integrations.md`, au moins un test ciblé qui verrouille la règle.

## 3. Rapport dans /tmp/task_done.md
- `git diff --stat origin/main...HEAD` ;
- la **sortie brute** de chaque commande ci-dessus ;
- les constats avec fichier + ligne ;
- verdict final sur une ligne : `VERDICT: APPROVE` ou `VERDICT: CHANGES_REQUESTED`, avec la liste précise des blocages éventuels (fichiers + lignes).
