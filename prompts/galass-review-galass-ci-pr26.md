# Revue pré-merge + audit sécurité anti-fuite (lecture seule) : galass-ci PR #26 — workflows Shorebird + Fastlane

Dépôt cible : `LordThiouk/galass-ci` (**dépôt public**). Branche de revue : `review/shorebird-fastlane-workflows-pr26` (copie de `feat/shorebird-fastlane-workflows`, tête attendue `6fc302a6`). PR brouillon #26 vers `main`.
Dépôts extra en lecture seule : `extra/Galass_Rider` et `extra/Galass_Driver` (lis-y `origin/feat/fastlane-shorebird-ci`, ex. `git -C extra/Galass_Rider show origin/feat/fastlane-shorebird-ci:fastlane/Fastfile`).

## Règles strictes (lecture seule)
- **Revue en lecture seule.** Ne modifie, ne crée et ne supprime **aucun** fichier du dépôt cible (ni des dépôts extra). Aucun `git commit`, aucun `git push`, aucun tag, aucune release, aucun build Codemagic / Shorebird / Fastlane réel, aucune publication.
- Tu es sur une **branche de revue dédiée** (`review/shorebird-fastlane-workflows-pr26`), copie exacte de la branche de la PR (`feat/shorebird-fastlane-workflows`). Ne touche jamais à la branche de la PR ni à `main`.
- **Rapport final :** écris-le **uniquement dans `/tmp/task_done.md`** (hors du dépôt), puis arrête-toi immédiatement. **N'écris jamais `task_done.md` à la racine du dépôt** : le workflow committe et pousse tout fichier non suivi laissé dans le dépôt.
- N'utilise pas `gh`, `ssh` ni `scp`. N'affiche, n'écris et ne commite aucun secret.
- Recherches (`rg`, `grep`, `find`, glob) : exclure toujours `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods`, `android/.gradle`, `vendor`. Arrête-toi après deux passes vides.
- **N'invente aucun résultat.** Si une commande n'a pas pu être lancée, écris-le explicitement avec la raison.

## 1. Diff contre main
- `git fetch origin main` puis `git rev-parse HEAD`, `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`.
- Fichiers attendus (et seulement ceux-là) : `docs/patches/shorebird-patch.yml`, `docs/patches/store-release.yml`, `docs/SHOREBIRD_FASTLANE_CI.md`, `scripts/test_release_workflows_security.sh`, `README.md`.
- Conformément à la règle du 24/11/2026, les workflows sont livrés sous `docs/patches/` ; vérifie qu'**aucun** fichier n'est sous `.github/workflows/`.

## 2. Vérifications obligatoires (exécute-les RÉELLEMENT et recopie la sortie brute)
1. `bash scripts/test_release_workflows_security.sh` ; lis aussi le script et dis s'il contrôle réellement les points de sécurité du point 3 ou seulement en surface.
2. Validation YAML des 2 fichiers : `python3 -c "import yaml; [yaml.safe_load(open(f)) for f in ['docs/patches/shorebird-patch.yml','docs/patches/store-release.yml']]; print('YAML OK')"` (si PyYAML absent, utilise un autre parseur disponible et dis lequel).
3. Audit sécurité dépôt public, point par point, avec fichier + ligne :
   - déclenchement `workflow_dispatch` uniquement (aucun `pull_request`, `pull_request_target`, `push`, `workflow_run`) ;
   - `permissions:` minimales (`contents: read`) ;
   - Environments protégés `production-patch` et `production-release` sur tous les jobs qui lisent des secrets ;
   - `persist-credentials: false` sur chaque checkout ;
   - aucun secret exposé dans les logs, artefacts, résumés, sorties de job ou variables non protégées (pas de `set -x`, pas d'`echo`/`cat` de secret, pas de secret passé en argument visible, pas d'upload d'artefact contenant keystore/JSON/certificats) ;
   - entrées `workflow_dispatch` (branche/tag, version, track) validées avant usage dans le shell (pas d'injection) ;
   - fichiers sensibles (keystore, JSON Play Store, clé ASC .p8, certificats/profils Match) écrits dans `$RUNNER_TEMP` en `0600`, jamais dans l'espace de travail, et nettoyés dans une étape `if: always()` ;
   - aucun secret en dur, aucune fuite possible vers le dépôt public.
4. Cohérence entre `docs/patches/*.yml`, `docs/SHOREBIRD_FASTLANE_CI.md`, Rider PR #60 et Driver PR #28 :
   - noms de secrets et d'environments identiques entre workflows et doc ;
   - lanes Fastlane appelées (`fastlane android <track>`, `fastlane ios <track>`) existantes dans les deux Fastfile ;
   - valeur de `USE_SHOREBIRD` attendue par les Fastfile (`1` ou `true`) identique à celle passée par `store-release.yml` ;
   - Flutter `3.44.9` (et jamais `3.50.1`) : vérifie la version réellement épinglée dans **chaque** job, y compris `shorebird-patch.yml` ;
   - `--no-codesign` pour le patch iOS ;
   - chemins des keystores / JSON attendus par les Fastfile (variables d'environnement) correspondent à ceux écrits par le workflow.

## 3. Rapport dans /tmp/task_done.md
- `git diff --stat origin/main...HEAD` ;
- la **sortie brute** de chaque commande ci-dessus ;
- le tableau de l'audit sécurité (point, OK/KO, fichier + ligne) ;
- verdict final sur une ligne : `VERDICT: APPROVE` ou `VERDICT: CHANGES_REQUESTED`, avec la liste précise des blocages éventuels (fichiers + lignes).
