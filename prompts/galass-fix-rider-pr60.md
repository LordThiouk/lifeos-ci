# Correctif ciblé : Galass Rider PR #60 — `ios beta` sans `ipa:` avec Shorebird

Dépôt cible : `LordThiouk/Galass_Rider`. Branche : `feat/fastlane-shorebird-ci` (tête attendue `21dfb773`). PR #60 vers `main`.
La revue pré-merge de la PR #60 a conclu `CHANGES_REQUESTED` avec un seul blocage. Corrige uniquement ce qui suit.

## Règles strictes
- Travaille uniquement sur `feat/fastlane-shorebird-ci`. Ne touche ni à `main` ni à une autre branche. Pas de force push.
- Pas de build Codemagic / Shorebird / Fastlane réel, pas d'upload TestFlight, aucune publication. N'utilise pas `gh`, `ssh` ni `scp`. N'affiche, n'écris et ne commite aucun secret.
- **Aucun fichier parasite** : `task_done.md` à la racine du dépôt est interdit (le workflow committe tout fichier non suivi). Si un résumé final est demandé, écris-le dans `/tmp/task_done.md`. Supprime tout fichier temporaire ou généré (`.dart_tool` mis à part s'il est déjà ignoré) avant le commit, puis vérifie `git status --porcelain`.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor`. Arrête-toi après deux passes vides.
- **Commits de point de contrôle** : un commit `wip: <étape>` après chaque sous-étape terminée, pour ne rien perdre si le job est coupé.
- N'invente aucun résultat : recopie la sortie brute réelle des commandes.

## Correctifs demandés
1. **Blocage** — `fastlane/Fastfile` ligne ~454, lane `ios beta` : `upload_to_testflight` ne reçoit pas `ipa:`, donc `USE_SHOREBIRD=1 bundle exec fastlane ios beta` échoue avec « No ipa or pkg file given ». Corrige : récupère le chemin retourné par `ios_release!` (qui retourne celui de `place_ipa!` en mode Shorebird) et passe-le explicitement en `ipa:` à `upload_to_testflight` quand `USE_SHOREBIRD == "1"`. Ne casse pas le comportement sans Shorebird (gym) : si gym produit l'IPA au même emplacement attendu, tu peux passer `ipa:` dans les deux cas, sinon garde le comportement actuel hors Shorebird. Vérifie aussi que le chemin retourné par `gym_ios_release!` est bien un chemin d'IPA si tu l'utilises.
2. **IPA périmée** — `place_ipa!` (ligne ~255) fait `return dest if File.exist?(dest)` : une IPA d'un build précédent peut être réutilisée. Corrige pour ne jamais réutiliser une IPA périmée : supprime l'ancienne IPA de destination avant le build (ou sélectionne uniquement l'artefact fraîchement produit par le build en cours).
3. **CHANGELOG** — `CHANGELOG.md` ligne 12 : remplace « (PR à venir) » par « (PR #60) ».
4. **Test ciblé** — ajoute dans `test/fastlane_shorebird_test.dart` au moins un test qui vérrouille la correction : la lane `ios beta` passe `ipa:` à `upload_to_testflight` (et, si possible, que `place_ipa!` ne réutilise pas une IPA périmée).
5. **Codemap** — mets à jour `docs/CODEMAPS/ci.md` seulement si un contrat ou un flux de release change (sinon dis-le dans le résumé).

## Vérifications obligatoires (exécute-les RÉELLEMENT, recopie la sortie brute)
1. `ruby -c fastlane/Fastfile`
2. `flutter test test/fastlane_shorebird_test.dart` (si Flutter absent ou pas en 3.44.x, tu peux installer Flutter `3.44.9` dans `/tmp/flutter-sdk`, hors dépôt ; jamais `3.50.1`. Si impossible, dis-le sans inventer).
3. `git diff --stat origin/main...HEAD` et `git status --porcelain` avant le push.

## Fin
- Commite et pousse sur `feat/fastlane-shorebird-ci`.
- Résumé final dans `/tmp/task_done.md` : fichiers modifiés, SHA du commit poussé, sorties brutes des vérifications.
