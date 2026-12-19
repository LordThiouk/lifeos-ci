# Accepter les licences Android SDK dans shorebird-patch.yml et store-release.yml

Dépôt cible : `LordThiouk/galass-ci` (**dépôt PUBLIC**). Branche de travail : `fix/android-sdk-licenses-20261219` (créée depuis `main` @ `41bd5ec631149a21792dbdd2a8afe3d2ca097f2e`).

## Contexte (prouvé par les logs)
Les runs Shorebird patch Android Rider (50552430596) et Driver (50552433993) échouent dans Gradle avec `LicenceNotAcceptedException` pour `ndk;29.0.14033849` : les licences Android SDK ne sont pas acceptées sur le runner GitHub `ubuntu-latest`. Les workflows utilisent `set -euo pipefail`, donc `yes | sdkmanager --licenses` renverrait le code 141 (SIGPIPE) si on l'écrit naïvement.

## À faire
1. `git rev-parse HEAD` et `git log -3 --oneline`. Lire `.github/workflows/shorebird-patch.yml` et `.github/workflows/store-release.yml`.
2. Dans `shorebird-patch.yml`, job `patch-android` : ajouter une étape **« Accept Android SDK licenses »** juste après « Setup Shorebird and Flutter » et **avant** « Apply Shorebird Android patch ».
3. Dans `store-release.yml`, job `release-android` : même étape, juste après « Setup Shorebird and Flutter » et **avant** « Run Fastlane Android release » (placement exact : avant tout build Android ; reste dans `release-android`, jamais dans les jobs iOS).
4. Contenu de l'étape (adapte seulement si nécessaire, garde la logique) :
   ```
   - name: Accept Android SDK licenses
     run: |
       set -euo pipefail
       sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
       sdkmanager="$sdk_root/cmdline-tools/latest/bin/sdkmanager"
       if [ ! -x "$sdkmanager" ]; then
         sdkmanager="$(command -v sdkmanager || true)"
       fi
       if [ -z "$sdkmanager" ] || [ ! -x "$sdkmanager" ]; then
         echo "sdkmanager introuvable (sdk_root=$sdk_root)" >&2
         exit 1
       fi
       # yes renvoie SIGPIPE (141) quand sdkmanager ferme stdin : on neutralise pipefail localement
       set +o pipefail
       yes | "$sdkmanager" --sdk_root="$sdk_root" --licenses >/dev/null || true
       set -o pipefail
       echo "Android SDK licenses accepted (sdk_root=$sdk_root)"
   ```
   Attention : dans le YAML, `${ANDROID_SDK_ROOT...}` est du shell bash (dans un bloc `run: |`), pas une expression GitHub `${{ }}` ; ne pas les confondre. Ne mets aucun secret dans cette étape. Après `--licenses`, vérifie que l'étape échoue si aucune licence n'est présente dans `$sdk_root/licenses/` (ex. `[ -d "$sdk_root/licenses" ] && [ -n "$(ls -A "$sdk_root/licenses")" ] || { echo "licenses dir vide" >&2; exit 1; }`).
5. **Flags Shorebird : ne rien changer.** `shorebird.yaml` de Rider et de Driver : `app_id` par défaut == `flavors.android-production`, donc pas de `--flavor` à ajouter. Pour `--track` : la logique existante (`--staging` seulement si `TRACK=staging`, stable par défaut) reste telle quelle ; **n'ajoute pas `--track=stable`**.
6. Valider la syntaxe YAML des deux fichiers (`python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' <fichier>`, ou `actionlint` si disponible ; sinon `ruby -ryaml -e 'YAML.load_file(ARGV[0])'`). Lancer `bash scripts/test_release_workflows_security.sh` et `gitleaks detect --no-git` si disponibles. Donne les sorties brutes.
7. `git diff --stat` : seuls ces deux fichiers doivent avoir changé. `git ls-files | grep '^docs/' || echo "pas de docs/"`.
8. Committer sur `fix/android-sdk-licenses-20261219` (ex. `ci: accept Android SDK licenses before Shorebird/Fastlane Android builds`). Un commit `wip:` est accepté après chaque fichier fini.

## Règles strictes
- **Dépôt PUBLIC** : AUCUN dossier `docs/`, aucun `CHANGELOG.md`, aucune doc, aucun secret, aucun token, aucun fichier de prompt, compte rendu de run, log ou `task_done.md` dans le dépôt.
- Ne modifie que `.github/workflows/shorebird-patch.yml` et `.github/workflows/store-release.yml`. Ne touche ni permissions, environments, secrets, conditions `if:`, concurrency, inputs, jobs iOS.
- Travaille uniquement sur `fix/android-sdk-licenses-20261219`. Ne modifie jamais `main`, aucun merge.
- Si `task.yml` n'ouvre pas déjà la PR, ouvrir une PR **brouillon** vers `main`. Sinon, ne pas en créer une deuxième.
- Ne déclenche aucun workflow (surtout pas shorebird-patch ni store-release).
- Exclure `node_modules`, `.git`, `dist`, `build` de toute recherche ; s'arrêter après deux passes vides.
- N'invente aucun résultat : cite fichier + ligne ; si une commande n'a pas pu tourner, dis-le avec la raison.
- Reste sous 28 minutes.

## Livrables
- Les deux workflows corrigés et committés.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis le diff, les sorties brutes de validation YAML / test sécurité / gitleaks, la confirmation qu'aucun `docs/` n'existe, et le SHA du commit.
