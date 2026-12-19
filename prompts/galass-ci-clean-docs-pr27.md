# Nettoyage galass-ci PR #27 — zéro `docs/` sur le dépôt public

## Contexte
Branche de travail : `feat/activate-shorebird-fastlane-workflows` (PR #27 sur `LordThiouk/galass-ci`).
Les deux workflows sont désormais en place dans `.github/workflows/shorebird-patch.yml` et `.github/workflows/store-release.yml`, et le dossier `docs/` a été supprimé du dépôt public.

## Règles strictes
- **NE PAS** modifier ni toucher aucun fichier sous `.github/workflows/` (le jeton CI ne peut pas pousser `.github/workflows/`).
- **NE PAS** créer de dossier `docs/` ni de fichier de documentation.
- Exclure `.git`, `node_modules`, `dist`, `build` de toute recherche (`rg --glob '!.git'`), et s'arrêter après deux passes vides.
- Ne commiter aucun fichier parasite (`task_done.md` reste hors commit si le harnais le lit à la racine, ou laisse le harnais gérer `task_done.md` sans le commiter).

## Modifications à faire (uniquement 2 fichiers)
1. **`README.md`** :
   - Remplacer la ligne 8 pour décrire brièvement `shorebird-patch.yml` et `store-release.yml` (`workflow_dispatch` uniquement, patch OTA et release store Rider/Driver), **sans aucune mention** de `docs/`, `docs/patches/` ou `docs/SHOREBIRD_FASTLANE_CI.md`.
2. **`scripts/test_release_workflows_security.sh`** :
   - Supprimer la boucle qui cherche dans `$ROOT/docs/patches/*.yml`.
   - Ne tester que `$ROOT/.github/workflows/shorebird-patch.yml` et `$ROOT/.github/workflows/store-release.yml` (en échouant si l'un des deux manque).
   - Ajouter une vérification explicite qui échoue (`FAIL`) si un dossier `$ROOT/docs` existe sur ce dépôt public.

## Vérifications obligatoires (coller les sorties brutes dans `task_done.md`)
1. `test ! -d docs && echo "NO_DOCS_DIR_OK"`
2. `grep -rn -E 'docs/patches|SHOREBIRD_FASTLANE_CI' README.md scripts/test_release_workflows_security.sh ; echo "grep_exit=$?"` (doit retourner `grep_exit=1`)
3. `bash scripts/test_release_workflows_security.sh ; echo "security_exit=$?"` (doit afficher `OK: 2 workflow(s) conformes` et `security_exit=0`)
4. `python3 -c "import yaml; [yaml.safe_load(open(f)) for f in ['.github/workflows/shorebird-patch.yml', '.github/workflows/store-release.yml']]; print('YAML_OK')" ; echo "yaml_exit=$?"`
5. `git diff --name-only` (doit lister uniquement `README.md` et `scripts/test_release_workflows_security.sh`)
6. Commiter sur `feat/activate-shorebird-fastlane-workflows` (`chore: retirer toute référence à docs/ dans README et le test sécurité`) puis vérifier `git status --porcelain`.
