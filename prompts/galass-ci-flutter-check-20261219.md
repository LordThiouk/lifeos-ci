# Créer le workflow Flutter analyze/test sur galass-ci

Dépôt cible : `LordThiouk/galass-ci` (**dépôt PUBLIC**). Branche de travail : `feat/flutter-check-ci` (créée depuis `main` @ `f52e98ab1567d40cb74b6c4cf3744a3f7a8251fb`).

## Objectif
Ajouter un workflow `.github/workflows/flutter-check.yml` qui lance `flutter analyze` et `flutter test` sur une branche ou un SHA de `LordThiouk/Galass_Rider` ou `LordThiouk/Galass_Driver`, avec Flutter `3.44.9`. But : vérifier les PR de correctifs Crashlytics (Rider #62, Driver #30) avant toute fusion ou patch OTA Shorebird. Le workflow ne modifie aucun code du dépôt testé et ne publie rien.

## Constats vérifiés sur `main` de galass-ci (API GitHub, 19/12/2026)
- Secrets **au niveau dépôt** : `GALASS_CI_DISPATCH_TOKEN`, `GALASS_DEV_TOKEN`, `GALASS_SMOKE_USER_TOKEN`, `GALASS_STAGING_URL`, `GALASS_TOKEN`, `ISA_STAMP_KEY`, `LIFEOS_READ_TOKEN`, `OC_NOTIFY_KEY`, `OC_NOTIFY_URL`, `VPS_HOST`, `VPS_HOST_FINGERPRINT`, `VPS_SSH_KEY`, `VPS_USER`.
- `GALASS_REPOS_READ_TOKEN` (PAT lecture seule sur `Galass_Rider`, `Galass_Driver`, `galass-certificates`) n'existe **que** dans les environments `production-patch` et `production-release`. Ces deux environments exigent l'approbation de `LordThiouk` et n'acceptent que `main` : un job qui les utilise attend une approbation manuelle.
- `phpunit.yml` et `deploy-staging-branch.yml` font le checkout privé avec le secret de dépôt `secrets.GALASS_TOKEN`, sans environment. `shorebird-patch.yml` et `store-release.yml` utilisent `secrets.GALASS_REPOS_READ_TOKEN` dans leur environment protégé, avec Flutter `3.44.9`.
- On ne sait pas encore si `GALASS_TOKEN` lit `Galass_Rider` / `Galass_Driver` (il est documenté pour `Galass_backend`).

## À faire
1. `git rev-parse HEAD` et `git log -3 --oneline`. Lire `.github/workflows/phpunit.yml`, `.github/workflows/shorebird-patch.yml`, `scripts/test_release_workflows_security.sh` et `README.md`.
2. Créer `.github/workflows/flutter-check.yml` :
   - `on: workflow_dispatch` uniquement, avec les inputs :
     - `repo` : `type: choice`, options `Galass_Rider`, `Galass_Driver`, requis ;
     - `ref` : `type: string`, requis, « branche ou SHA à tester ».
   - `permissions: contents: read` au niveau workflow.
   - **Aucun `environment:`** : le job doit pouvoir tourner sans approbation manuelle.
   - Étape de validation des inputs : `repo` doit être exactement `Galass_Rider` ou `Galass_Driver` ; `ref` non vide, sans `..`, sans `-` initial, caractères `[A-Za-z0-9._/+-]` seulement (même logique que l'étape « Validate inputs » de `shorebird-patch.yml`). Passer les valeurs par `env:`, jamais en interpolation directe dans le script.
   - Checkout `actions/checkout@v4` de `LordThiouk/${{ inputs.repo }}` avec `ref: ${{ inputs.ref }}`, `path: app`, `persist-credentials: false`, et `token: ${{ secrets.GALASS_TOKEN }}` (secret de dépôt). Si le checkout échoue faute de droits, l'étape doit afficher un message clair (sans aucune valeur de secret) indiquant que le token de lecture n'a pas accès au dépôt.
   - Installer Flutter `3.44.9` stable avec cache (par ex. `subosito/flutter-action@v2`, `flutter-version: '3.44.9'`, `channel: stable`, `cache: true`). Ne jamais utiliser `3.50.1`.
   - Dans `working-directory: app` : `flutter --version`, `flutter pub get`, `flutter analyze`, `flutter test`. Ne pas ajouter `--flavor`. Ne rien modifier dans `app/`, ne rien publier, ne déclencher aucun autre workflow.
   - Aucun secret affiché : pas de `set -x`, pas d'`echo` d'un secret, pas de token dans une URL de log.
3. Mettre à jour `README.md` (une ligne décrivant `flutter-check.yml`), sans citer de valeur de secret.
4. Lancer `bash scripts/test_release_workflows_security.sh` et `gitleaks detect --no-git` (ou équivalent) ; donner les sorties brutes. Valider la syntaxe YAML (`python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' .github/workflows/flutter-check.yml` ou `actionlint` si disponible).
5. Committer (`wip: ...` puis commit final) sur `feat/flutter-check-ci`.

## Règles strictes
- **Dépôt PUBLIC** : AUCUN dossier `docs/`, aucune doc sensible, aucun secret, aucun token, aucun fichier de prompt, compte rendu de run ou `task_done.md` dans le dépôt.
- Ne modifie que `.github/workflows/flutter-check.yml` et, si utile, `README.md`. Ne touche pas aux workflows existants.
- Travaille uniquement sur `feat/flutter-check-ci`. Ne modifie jamais `main`, aucun merge, ne pousse jamais toi-même (le workflow pousse et ouvre la PR brouillon).
- Ne déclenche aucun workflow (`shorebird-patch`, `store-release`, etc.).
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`, `vendor` ; arrête-toi après deux recherches vides.
- N'invente aucun résultat : cite fichier + ligne, donne les sorties brutes ; si une commande n'a pas pu tourner, dis-le avec la raison.
- Reste sous 28 minutes.

## Livrables
- `.github/workflows/flutter-check.yml` committé sur `feat/flutter-check-ci`.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis le contenu du workflow (résumé), le secret de checkout utilisé, les sorties brutes du test sécurité, de gitleaks et de la validation YAML, la confirmation qu'aucun `docs/` n'existe, et le SHA des commits.
