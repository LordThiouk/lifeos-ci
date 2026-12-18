# Revue pré-merge (lecture seule) : Galass Driver PR #28 — version courte

Dépôt cible : `LordThiouk/Galass_Driver`. Branche de revue : `review/fastlane-shorebird-pr28` (copie de `feat/fastlane-shorebird-ci`, tête attendue `58b4e861`). PR #28 vers `main`. Aucun dépôt supplémentaire.

## Règles strictes
- Lecture seule : ne modifie, ne crée et ne supprime aucun fichier du dépôt. Aucun commit, aucun push. Ne touche ni à la branche de la PR ni à `main`.
- **Rapport uniquement dans `/tmp/task_done.md`**, jamais `task_done.md` à la racine du dépôt. N'utilise pas `gh`, `ssh`, `scp`. Aucun secret affiché.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor`.
- N'invente aucun résultat. Sois rapide : reste largement sous 28 minutes.

## À faire
1. `git fetch origin main` puis `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`.
2. Exécute RÉELLEMENT et affiche la sortie brute :
   1. `ruby -c fastlane/Fastfile`
   2. `flutter test test/fastlane_shorebird_test.dart` (si Flutter absent ou pas en 3.44.x, installe Flutter `3.44.9` dans `/tmp/flutter-sdk`, jamais `3.50.1` ; si impossible, dis-le).
3. Vérifie uniquement :
   1. `upload_to_testflight` dans la lane `ios beta` passe-t-il `ipa:` quand `USE_SHOREBIRD == "1"` ?
   2. Risque de réutiliser une IPA périmée ?
   3. Flutter `3.44.9` par défaut (jamais `3.50.1`), activation par `USE_SHOREBIRD == "1"`, absence de secrets et de fichiers parasites (`task_done.md`), règle hors ISA respectée (`CHANGELOG.md` mentionnant `#28`, `docs/CODEMAPS/integrations.md` à jour, au moins un test ciblé).

## Rapport dans /tmp/task_done.md
Diff stat, sorties brutes, constats avec fichier + ligne, puis dernière ligne exacte :
`VERDICT: APPROVE` ou `VERDICT: CHANGES_REQUESTED — <cause courte>`.
