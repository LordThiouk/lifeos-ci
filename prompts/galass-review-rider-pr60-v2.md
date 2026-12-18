# Revue pré-merge finale (lecture seule) : Galass Rider PR #60 — Fastlane + Shorebird

Dépôt cible : `LordThiouk/Galass_Rider`. Branche de revue : `review/fastlane-shorebird-pr60-v2` (copie de `feat/fastlane-shorebird-ci`, tête attendue `9ed7cf5c`). PR #60 vers `main`. Aucun dépôt supplémentaire.

## Règles strictes (lecture seule)
- **Lecture seule stricte** : ne modifie, ne crée et ne supprime aucun fichier du dépôt. Aucun commit, aucun push. Ne touche ni à la branche de la PR ni à `main`.
- **Rapport uniquement dans `/tmp/task_done.md`**, jamais `task_done.md` à la racine du dépôt.
- Pas de build Codemagic / Shorebird / Fastlane réel, pas d'upload TestFlight. N'utilise pas `gh`, `ssh` ni `scp`. N'affiche aucun secret.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor`.
- N'invente aucun résultat. Si une commande n'a pas pu être lancée, dis-le avec la raison. Reste largement sous 28 minutes.

## À faire
1. `git fetch origin main` puis `git rev-parse HEAD`, `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`.
2. Exécute RÉELLEMENT et affiche la sortie brute :
   1. `ruby -c fastlane/Fastfile`
   2. `flutter test test/fastlane_shorebird_test.dart` (si Flutter absent ou pas en 3.44.x, tu peux installer Flutter `3.44.9` dans `/tmp/flutter-sdk`, hors dépôt ; jamais `3.50.1`).
3. Vérifie :
   1. `upload_to_testflight` passe bien `ipa:` dans la lane `ios beta` quand `USE_SHOREBIRD == "1"` (plus d'erreur « No ipa or pkg file given ») ;
   2. `place_ipa!` ne réutilise plus d'IPA périmée d'un build précédent ;
   3. `CHANGELOG.md` mentionne `(PR #60)` et plus « PR à venir » ;
   4. Flutter `3.44.9` par défaut pour Shorebird, et `3.50.1` n'apparaît nulle part ;
   5. aucun secret en dur, aucun fichier parasite (`task_done.md`, fichiers temporaires) dans `git diff --name-only origin/main...HEAD` et `git status --porcelain`.

## Rapport dans /tmp/task_done.md
Diff stat, sorties brutes des commandes, constats avec fichier + ligne, puis dernière ligne exacte :
`VERDICT: APPROVE` ou `VERDICT: CHANGES_REQUESTED — <cause courte>`.
