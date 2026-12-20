# shorebird-patch.yml : keystore Android (key.properties) + option allow_diffs

Dépôt cible : `LordThiouk/galass-ci` (**dépôt PUBLIC**). Branche de travail : `fix/shorebird-patch-keystore-allow-diffs` (créée depuis `main` @ `9a4b9034491947d6da5637e41e814ad18088685d`). PR vers `main`.

## Contexte
- Patch OTA **Rider Android** : échoue faute de signature release. Gradle lit `android/key.properties`, absent sur le runner.
- Patch OTA **Driver Android** : Shorebird refuse à cause d'un diff natif/assets ; il faut pouvoir passer `--allow-native-diffs --allow-asset-diffs`.
- Les apps sont clonées dans `path: app`. `rootProject` = dossier `android/` de l'app, donc le fichier attendu est `app/android/key.properties`.

## Faits vérifiés (ne pas re-chercher ailleurs)
- `Galass_Rider/android/app/build.gradle.kts` : si `CM_KEYSTORE_PATH` est absent, lit `rootProject.file("key.properties")` avec les clés `storeFile`, `storePassword`, `keyAlias`, `keyPassword` ; `storeFile = file(<valeur>)` (un chemin absolu est accepté).
- `Galass_Driver/android/app/build.gradle.kts` : lit `rootProject.file("key.properties")` s'il existe, mêmes clés `storeFile`, `storePassword`, `keyAlias`, `keyPassword` ; `storeFile = file(storePath)`. `android/key.properties.example` liste ces 4 clés.
- Les deux dépôts ignorent `key.properties`, `*.jks`, `*.keystore` dans `android/.gitignore`.
- Convention de décodage dans `.github/workflows/store-release.yml` (job `release-android`) : `umask 077`, `: "${VAR:?missing NOM}"` pour chaque secret, `echo "::add-mask::..."`, `printf '%s' "$B64" | base64 --decode > fichier`, `chmod 600`. Rider = secrets `RIDER_KEYSTORE_BASE64`, `RIDER_KEYSTORE_PASSWORD`, `RIDER_KEY_PASSWORD`, `RIDER_KEY_ALIAS` ; Driver = `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS`.
- Le job `patch-android` de `shorebird-patch.yml` a déjà `environment: production-patch`.

## À faire (uniquement `.github/workflows/shorebird-patch.yml`)
1. `git rev-parse HEAD` et `git log -3 --oneline`. Lire `.github/workflows/shorebird-patch.yml` et la partie keystore de `.github/workflows/store-release.yml`.

2. **Input `allow_diffs`** dans `on.workflow_dispatch.inputs` :
   ```yaml
      allow_diffs:
        description: Autoriser les diffs natifs et d'assets (Shorebird --allow-native-diffs --allow-asset-diffs)
        required: false
        default: false
        type: boolean
   ```
   Job `validate` : ajouter `allow_diffs: ${{ steps.validate.outputs.allow_diffs }}` sous `outputs:`, passer `INPUT_ALLOW_DIFFS: ${{ inputs.allow_diffs }}` dans l'`env:` de l'étape `validate`, vérifier `case "$INPUT_ALLOW_DIFFS" in true|false) ;; *) fail "allow_diffs" ;; esac` (si vide, traiter comme `false`), et ajouter `echo "allow_diffs=$INPUT_ALLOW_DIFFS"` au bloc qui écrit dans `"$GITHUB_OUTPUT"`.

3. **Étape keystore** dans `patch-android`, après « Accept Android SDK licenses » et avant « Apply Shorebird Android patch » :
   ```yaml
      - name: Prepare Android release keystore
        env:
          APP: ${{ needs.validate.outputs.app }}
          RIDER_KEYSTORE_B64: ${{ secrets.RIDER_KEYSTORE_BASE64 }}
          RIDER_STORE_PASS: ${{ secrets.RIDER_KEYSTORE_PASSWORD }}
          RIDER_KEY_PASS: ${{ secrets.RIDER_KEY_PASSWORD }}
          RIDER_ALIAS: ${{ secrets.RIDER_KEY_ALIAS }}
          DRIVER_KEYSTORE_B64: ${{ secrets.KEYSTORE_BASE64 }}
          DRIVER_STORE_PASS: ${{ secrets.KEYSTORE_PASSWORD }}
          DRIVER_KEY_PASS: ${{ secrets.KEY_PASSWORD }}
          DRIVER_ALIAS: ${{ secrets.KEY_ALIAS }}
        run: |
          set -euo pipefail
          umask 077
          case "$APP" in
            rider)
              KS_B64="$RIDER_KEYSTORE_B64"; STORE_PASS="$RIDER_STORE_PASS"; KEY_PASS="$RIDER_KEY_PASS"; ALIAS="$RIDER_ALIAS" ;;
            driver)
              KS_B64="$DRIVER_KEYSTORE_B64"; STORE_PASS="$DRIVER_STORE_PASS"; KEY_PASS="$DRIVER_KEY_PASS"; ALIAS="$DRIVER_ALIAS" ;;
            *) echo "app invalide: $APP" >&2; exit 1 ;;
          esac
          : "${KS_B64:?missing keystore base64 secret}"
          : "${STORE_PASS:?missing keystore password secret}"
          : "${KEY_PASS:?missing key password secret}"
          : "${ALIAS:?missing key alias secret}"
          echo "::add-mask::${KS_B64}"
          echo "::add-mask::${STORE_PASS}"
          echo "::add-mask::${KEY_PASS}"
          echo "::add-mask::${ALIAS}"
          KS_FILE="$RUNNER_TEMP/galass-release.jks"
          printf '%s' "$KS_B64" | base64 --decode > "$KS_FILE"
          chmod 600 "$KS_FILE"
          [ -s "$KS_FILE" ] || { echo "keystore décodé vide" >&2; exit 1; }
          mkdir -p app/android
          {
            printf 'storePassword=%s\n' "$STORE_PASS"
            printf 'keyPassword=%s\n' "$KEY_PASS"
            printf 'keyAlias=%s\n' "$ALIAS"
            printf 'storeFile=%s\n' "$KS_FILE"
          } > app/android/key.properties
          chmod 600 app/android/key.properties
          echo "Android release keystore prepared for $APP"
   ```
   Adapte seulement si nécessaire, garde cette logique. Ne jamais afficher (`cat`, `echo`) le contenu du keystore, de `key.properties` ni des mots de passe. Jamais `set -x`.

4. **Étape « Apply Shorebird Android patch »** : ajouter `ALLOW_DIFFS: ${{ needs.validate.outputs.allow_diffs }}` dans son `env:`, et dans le script, après la gestion de `TRACK` et avant `shorebird "${args[@]}"` :
   ```bash
          if [ "$ALLOW_DIFFS" = "true" ]; then
            args+=(--allow-native-diffs --allow-asset-diffs)
          fi
   ```
   Ne pas toucher au job `patch-ios`.

5. **Cleanup `patch-android`** (« Cleanup temporary and sensitive files », `if: always()`) : ajouter la suppression de `app/android/key.properties` et `"$RUNNER_TEMP/galass-release.jks"` (en plus des `rm` existants, sans rien retirer).

6. **Pas de `CHANGELOG.md`** dans galass-ci : n'en crée pas. Ne crée aucun dossier `docs/`.

## Vérifications (sorties brutes obligatoires)
- `python3 -c 'import yaml,sys; d=yaml.safe_load(open(sys.argv[1])); print("yaml ok", sorted(d[True]["workflow_dispatch"]["inputs"]) if True in d else sorted(d["on"]["workflow_dispatch"]["inputs"]))' .github/workflows/shorebird-patch.yml` (PyYAML charge la clé `on` comme `True`).
- `bash scripts/test_release_workflows_security.sh` et `gitleaks detect --no-git` si disponibles.
- `git diff` complet et `git diff --stat` : seul `.github/workflows/shorebird-patch.yml` doit changer.
- `git ls-files | grep -E '^docs/|(^|/)CHANGELOG' || echo "pas de docs/ ni CHANGELOG"`.
- Commit sur `fix/shorebird-patch-keystore-allow-diffs` (ex. `ci: add Android keystore signing and allow_diffs option to shorebird-patch`). Un commit `wip:` est accepté après chaque sous-étape.

## Règles strictes
- **Dépôt PUBLIC** : aucun dossier `docs/`, aucune doc, aucun secret, token ou mot de passe écrit en dur ou affiché, aucun fichier de prompt, compte rendu, log ou `task_done.md` dans le dépôt.
- Ne modifie que `.github/workflows/shorebird-patch.yml`. Ne touche pas à `store-release.yml`, aux permissions, environments, concurrency, ni aux autres inputs.
- Travaille uniquement sur `fix/shorebird-patch-keystore-allow-diffs`. Jamais `main`, aucun merge, aucun push forcé.
- Si le workflow n'ouvre pas déjà la PR, ouvrir une PR **brouillon** vers `main` ; sinon ne pas en créer une deuxième.
- Ne déclenche aucun workflow (surtout pas shorebird-patch ni store-release).
- Recherches : exclure `node_modules`, `.git`, `dist`, `build` (`rg --glob '!node_modules' --glob '!.git'`) ; s'arrêter après deux passes vides.
- N'invente aucun résultat : cite fichier + ligne ; si une commande n'a pas pu tourner, dis-le avec la raison.
- Reste sous 28 minutes.

## Livrable
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis le diff, les sorties brutes de validation YAML / test sécurité / gitleaks, la confirmation absence de `docs/`, et le SHA du commit. Puis arrête-toi.
