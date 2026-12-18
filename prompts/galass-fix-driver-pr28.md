# Micro-correctif : Galass Driver PR #28 — CHANGELOG « PR #28 »

Dépôt cible : `LordThiouk/Galass_Driver`. Branche : `feat/fastlane-shorebird-ci`. PR #28 vers `main`.
La revue pré-merge de la PR #28 n'a relevé qu'un seul point : `CHANGELOG.md` indique encore « PR à venir ».

## Règles strictes
- Travaille uniquement sur `feat/fastlane-shorebird-ci`. Ne touche ni à `main` ni à une autre branche. Pas de force push.
- Pas de build Codemagic / Shorebird / Fastlane réel, pas d'upload. N'utilise pas `gh`, `ssh` ni `scp`. N'affiche, n'écris et ne commite aucun secret.
- **Aucun fichier parasite** : `task_done.md` à la racine du dépôt est interdit. Écris le résumé dans `/tmp/task_done.md`, puis vérifie `git status --porcelain`.
- N'invente aucun résultat : recopie la sortie brute réelle.

## À faire
1. Dans `CHANGELOG.md` (section `[Unreleased]`), remplacer « (PR à venir) » par « (PR #28) ».
2. Ne rien changer d'autre, sauf si un test échoue.
3. Exécute RÉELLEMENT et affiche la sortie brute :
   1. `ruby -c fastlane/Fastfile`
   2. `flutter test test/fastlane_shorebird_test.dart` (si Flutter absent ou pas en 3.44.x, tu peux installer Flutter `3.44.9` dans `/tmp/flutter-sdk`, hors dépôt ; jamais `3.50.1`).
4. Commiter uniquement `CHANGELOG.md` et pousser sur `feat/fastlane-shorebird-ci`. Avant le commit : `git diff --stat` et `git status --porcelain`.

## Fin
Résumé final dans `/tmp/task_done.md` : fichiers modifiés, SHA du commit poussé, sorties brutes des vérifications.
