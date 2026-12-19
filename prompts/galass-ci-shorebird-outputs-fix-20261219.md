# Corriger les outputs du job validate (shorebird-patch.yml et store-release.yml)

Dépôt cible : `LordThiouk/galass-ci` (**dépôt PUBLIC**). Branche de travail : `fix/shorebird-patch-outputs-20261219` (créée depuis `main` @ `d84c0ac9be2d7331b976fe2f6d59bb235c200502`).

## Contexte (relevé sur main)
Dans `.github/workflows/shorebird-patch.yml` et `.github/workflows/store-release.yml`, le job `validate` écrit ses valeurs dans `$GITHUB_OUTPUT` (étape « Validate workflow inputs », sans `id:`), mais le job n'a **aucun bloc `outputs:`**. Donc tous les `needs.validate.outputs.*` sont vides et les jobs aval sont sautés (run shorebird-patch 50550062957 : « Patch Android » et « Patch iOS » sautés alors que le run est « success »).

- `shorebird-patch.yml` : le job validate (ligne ~52) écrit `app`, `platform`, `ref`, `release_version`, `track`, `repository` (lignes ~97-103). Les jobs `patch-android` et `patch-ios` lisent `needs.validate.outputs.platform`, `.repository`, `.ref`, `.release_version`, `.track`.
- `store-release.yml` : le job validate (ligne ~49) écrit `app`, `platform`, `ref`, `track`, `repository` (lignes ~98-105). Les jobs `release-android` et `release-ios` lisent `needs.validate.outputs.platform`, `.repository`, `.ref`, `.app`, `.track`. Il a le **même défaut** (pas d'`outputs:`).

## À faire
1. `git rev-parse HEAD` et `git log -3 --oneline`. Lire les deux workflows.
2. Dans `.github/workflows/shorebird-patch.yml` : ajouter `id: validate` sur l'étape « Validate workflow inputs » et un bloc `outputs:` au niveau du job `validate` (après `timeout-minutes`) :
   ```
   outputs:
     app: ${{ steps.validate.outputs.app }}
     platform: ${{ steps.validate.outputs.platform }}
     ref: ${{ steps.validate.outputs.ref }}
     release_version: ${{ steps.validate.outputs.release_version }}
     track: ${{ steps.validate.outputs.track }}
     repository: ${{ steps.validate.outputs.repository }}
   ```
3. Dans `.github/workflows/store-release.yml` : même correction, avec les sorties `app`, `platform`, `ref`, `track`, `repository` (pas de `release_version` dans ce workflow).
4. Vérifier la cohérence : `grep -n 'needs.validate.outputs' <fichier>` ; chaque nom utilisé doit exister dans `outputs:` du job validate, et chaque clé de `outputs:` doit être écrite dans `$GITHUB_OUTPUT` (même nom). Ne rien changer d'autre (permissions, environments, secrets, conditions `if:`, concurrency, inputs).
5. Valider la syntaxe YAML des deux fichiers (`python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' <fichier>`, ou `actionlint` si disponible ; si le module yaml manque, essaie `ruby -ryaml -e 'YAML.load_file(ARGV[0])'` ou dis-le). Lancer `bash scripts/test_release_workflows_security.sh` et `gitleaks detect --no-git` si disponibles. Donne les sorties brutes.
6. `git diff --stat` : seuls ces deux fichiers doivent avoir changé. `git ls-files | grep '^docs/' || echo "pas de docs/"`.
7. Il n'y a **pas de CHANGELOG.md** sur galass-ci : n'en crée pas, ne crée aucune doc.
8. Committer sur `fix/shorebird-patch-outputs-20261219` (ex. `ci: expose validate outputs in shorebird-patch and store-release`).

## Règles strictes
- **Dépôt PUBLIC** : AUCUN dossier `docs/`, aucune doc sensible, aucun secret, aucun token, aucun fichier de prompt, compte rendu de run, log ou `task_done.md` dans le dépôt.
- Ne touche aucun autre fichier ni workflow.
- Travaille uniquement sur `fix/shorebird-patch-outputs-20261219`. Ne modifie jamais `main`, aucun merge.
- Si `task.yml` n'ouvre pas déjà la PR, ouvrir une PR **brouillon** vers `main`. Sinon, ne pas en créer une deuxième.
- Ne déclenche aucun workflow (surtout pas shorebird-patch ni store-release).
- Exclure `node_modules`, `.git`, `dist`, `build` de toute recherche ; s'arrêter après deux passes vides.
- N'invente aucun résultat : cite fichier + ligne ; si une commande n'a pas pu tourner, dis-le avec la raison.
- Reste sous 28 minutes.

## Livrables
- Les deux workflows corrigés et committés.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis le diff, les sorties brutes de validation YAML / test sécurité / gitleaks, la confirmation qu'aucun `docs/` n'existe, et le SHA du commit.
