# Revue pré-merge + audit sécurité (lecture seule) : galass-ci PR #26 — version courte

Dépôt cible : `LordThiouk/galass-ci`. Branche de revue : `review/shorebird-fastlane-workflows-pr26` (copie de `feat/shorebird-fastlane-workflows`, tête attendue `6fc302a6`). PR #26 vers `main`. Aucun dépôt supplémentaire.
Pour l'alignement, sache que les Fastfiles Rider et Driver attendent `USE_SHOREBIRD == "1"` et Flutter `3.44.9` par défaut : inutile de chercher d'autres dépôts.

## Règles strictes
- Lecture seule : ne modifie, ne crée et ne supprime aucun fichier du dépôt. Aucun commit, aucun push. Ne touche ni à la branche de la PR ni à `main`.
- **Rapport uniquement dans `/tmp/task_done.md`**, jamais `task_done.md` à la racine du dépôt. N'utilise pas `gh`, `ssh`, `scp`. Aucun secret affiché.
- Recherches : exclure `node_modules`, `.git`, `build`, `vendor`.
- N'invente aucun résultat. Sois rapide : reste largement sous 28 minutes.

## À faire
1. `git fetch origin main` puis `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`.
2. Exécute RÉELLEMENT et affiche la sortie brute :
   1. `bash scripts/test_release_workflows_security.sh`
   2. `python3 -c "import yaml, glob; [yaml.safe_load(open(f)) for f in glob.glob('docs/patches/*.yml')]; print('YAML_OK')"`
3. Vérifie uniquement :
   1. Sécurité dépôt public : déclenchement `workflow_dispatch` uniquement, Environments protégés (`production-patch`, `production-release`), `persist-credentials: false`, nettoyage des fichiers sensibles en `if: always()`, aucun fichier sous `.github/workflows/`, aucun secret en dur ni fuite dans logs/artefacts.
   2. Alignement Fastfiles Rider/Driver : `store-release.yml` passe-t-il `USE_SHOREBIRD=1` (et pas `true`) ? `shorebird-patch.yml` épingle-t-il `3.44.9` (et pas `3.44.8`) ? `--no-codesign` est-il utilisé pour le patch iOS ?

## Rapport dans /tmp/task_done.md
Diff stat, sorties brutes, constats avec fichier + ligne, puis dernière ligne exacte :
`VERDICT: APPROVE` ou `VERDICT: CHANGES_REQUESTED — <cause courte>`.
