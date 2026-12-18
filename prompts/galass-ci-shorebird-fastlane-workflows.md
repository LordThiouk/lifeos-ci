# Mission : workflows GitHub Actions Shorebird + Fastlane sur galass-ci (remplacer Codemagic), SANS AUCUNE FUITE car le dépôt est PUBLIC

## Contexte (lu via l'API GitHub sur main 9a45f38f)
- `LordThiouk/galass-ci` est **public**. Workflows existants : `phpunit.yml`, `deploy-staging-branch.yml`, `isa-human-tick.yml`, `isa-ops.yml` — tous en `workflow_dispatch`, `permissions: contents: read`, checkout privé avec `GALASS_TOKEN` et `persist-credentials: false`. Pas de dossier `docs/`, pas de `CHANGELOG.md`, pas de dossier `scripts/` à la racine.
- Secrets actuels de galass-ci : aucun secret de signature, pas de `SHOREBIRD_TOKEN`. Aucun Environment GitHub.
- Apps privées : `LordThiouk/Galass_Rider` (bundle `sn.galass.galassrider`, keystore via `RIDER_KEYSTORE_PATH`, `RIDER_KEY_ALIAS`, `RIDER_KEYSTORE_PASSWORD`, `RIDER_KEY_PASSWORD`, fallback `KEYSTORE_*`) et `LordThiouk/Galass_Driver` (bundle `sn.galass.galassdriver`, keystore via `KEYSTORE_PATH`, `KEY_ALIAS`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`). Les deux ont Fastlane (`Gemfile`, `fastlane/Fastfile`, `fastlane/Matchfile` → dépôt privé `LordThiouk/galass-certificates`), lanes Android `internal`/`alpha`, iOS `beta` (TestFlight)/`release`. Play JSON : `GOOGLE_PLAY_JSON_KEY`. ASC : `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH`. Match : `MATCH_PASSWORD`.
- Le mode `USE_SHOREBIRD=1` (+ `SHOREBIRD_FLUTTER_VERSION`, défaut `3.44.9`) est ajouté en parallèle aux Fastfile de Rider et Driver sur leurs branches `feat/fastlane-shorebird-ci`. Écris les workflows pour consommer ce mode.
- Releases actuelles compilées en Flutter `3.44.8` : un patch iOS sur ces releases risque un crash connu ; le patch iOS devient sûr après une release store en Flutter `3.44.9` (révision `0cae2fc0a4`).

## Emplacement des fichiers (IMPORTANT)
Le jeton CI n'a en général pas le droit d'écrire dans `.github/workflows/` (scope `workflow`), et le push échouerait. Donc :
- Écris les deux workflows **uniquement** dans `docs/patches/shorebird-patch.yml` et `docs/patches/store-release.yml` (fichiers YAML complets, prêts à être copiés tels quels dans `.github/workflows/`).
- Ne crée et ne modifie **aucun** fichier sous `.github/workflows/`.

## Travail à réaliser sur `feat/shorebird-fastlane-workflows`

### A. `docs/patches/shorebird-patch.yml` — patch OTA Shorebird
- `on: workflow_dispatch` uniquement. Inputs : `app` (choice : `rider`, `driver`), `platform` (choice : `android`, `ios`, `both`), `ref` (string, branche ou tag, défaut `main`), `release_version` (string, version Shorebird ciblée ex. `1.1.3+113`), `track` (choice : `stable`, `staging`, défaut `stable`).
- `permissions: contents: read` au niveau workflow. `concurrency` par app.
- Jobs : `validate` (ubuntu) qui valide tous les inputs ; `patch-android` sur `ubuntu-latest` si platform android/both : `shorebird patch --platforms=android` ; `patch-ios` sur `macos-latest` si platform ios/both : `shorebird patch --platforms=ios --no-codesign` (aucun certificat Apple). Chaque job de patch utilise `environment: production-patch`.
- Secrets : `SHOREBIRD_TOKEN` + un token de lecture des dépôts privés (réutilise `GALASS_TOKEN` s'il a la lecture, sinon nomme clairement le secret attendu, ex. `GALASS_REPOS_READ_TOKEN`).

### B. `docs/patches/store-release.yml` — release store Shorebird + Fastlane
- `on: workflow_dispatch` uniquement. Inputs : `app` (choice `rider`/`driver`), `platform` (choice `android`/`ios`/`both`), `ref` (string), `track` (choice : `internal`, `alpha` pour Android ; `beta`, `release` pour iOS — valide la cohérence track/plateforme dans `validate`).
- `permissions: contents: read`. Jobs avec `environment: production-release`.
- Android `ubuntu-latest` : installe Flutter/Shorebird, Ruby + `bundle install`, décode le keystore et le JSON Play dans `$RUNNER_TEMP`, exporte les variables keystore propres à l'app choisie, `USE_SHOREBIRD=1`, `SHOREBIRD_FLUTTER_VERSION=3.44.9`, puis `bundle exec fastlane android <track>`.
- iOS `macos-latest` : idem + clé API ASC (`.p8` dans `$RUNNER_TEMP`), keychain temporaire dédié pour Match, `MATCH_READONLY=1`, accès lecture à `galass-certificates`, `USE_SHOREBIRD=1`, `SHOREBIRD_FLUTTER_VERSION=3.44.9`, puis `bundle exec fastlane ios <track>`.
- Ne lance rien automatiquement : ces workflows ne seront appliqués et lancés qu'avec l'accord de Papa.

### C. Durcissement anti-fuite (EXIGENCE ABSOLUE, pour les deux workflows)
1. Déclenchement `workflow_dispatch` UNIQUEMENT : aucun `pull_request`, `pull_request_target`, `push`, `workflow_call`, `schedule`.
2. `permissions: contents: read` au niveau workflow.
3. `environment:` sur chaque job qui utilise un secret (`production-patch` / `production-release`).
4. Inputs stricts en `type: choice` quand c'est possible ; `ref` et `release_version` validés par regex stricte (`ref` : `^[A-Za-z0-9._/+-]+$`, refuser `..`) dans le job `validate` et avant usage. **Tous les inputs passent par `env:`**, jamais interpolés directement (`${{ inputs.* }}` ou `${{ github.event.inputs.* }}`) dans un bloc `run:`.
5. Logs publics : jamais `set -x`, jamais `printenv`/`env`/`set` sans filtre, jamais d'écho de secret. Tout secret décodé ou dérivé (ex. en-tête base64 d'authentification git) est masqué avec `echo "::add-mask::$VAR"`. Fichiers sensibles (`.jks`, JSON Google Play, `.p8`) écrits uniquement dans `$RUNNER_TEMP` avec `umask 077` et `chmod 600`. Décodage base64 sans afficher le contenu.
6. Checkout des dépôts privés (`Galass_Rider`, `Galass_Driver`, `galass-certificates`) avec `persist-credentials: false`. Pas de token dans une URL git persistée ; si un en-tête d'auth est nécessaire, le passer via `GIT_CONFIG_*`/`http.extraheader` éphémère et le masquer.
7. Étape finale `if: always()` dans chaque job : supprimer les fichiers sensibles de `$RUNNER_TEMP` (keystore, JSON, p8, export options) et, sur macOS, supprimer le keychain temporaire et restaurer le keychain par défaut.
8. Actions tierces épinglées par SHA complet si possible (au minimum version majeure officielle), et uniquement des actions officielles ou Shorebird officielles (`shorebirdtech/setup-shorebird`).

### D. Documentation `docs/SHOREBIRD_FASTLANE_CI.md`
- Comment appliquer les deux fichiers de `docs/patches/` vers `.github/workflows/`.
- Liste exacte des secrets à créer dans chaque Environment (`production-patch`, `production-release`), avec les noms différents Rider/Driver pour le keystore.
- Comment créer et verrouiller les Environments : Required reviewers, branches/tags de déploiement autorisés.
- Comment lancer un patch et une release, mapping des tracks vers les lanes Fastlane.
- Plan de migration depuis Codemagic sans coupure (garder Codemagic tant qu'une release complète n'est pas passée au vert sur GitHub Actions), et rappel Flutter `3.44.9` pour iOS.
- Aucune valeur secrète dans la doc.

### E. Test de sécurité `scripts/test_release_workflows_security.sh`
Script bash (sans dépendance non standard ; `python3` + PyYAML acceptés si présents sur le runner, sinon parsing texte robuste) qui vérifie, sur `docs/patches/*.yml` (et sur `.github/workflows/shorebird-patch.yml` / `store-release.yml` s'ils existent plus tard) :
- déclencheur unique `workflow_dispatch` ; absence de `pull_request`, `pull_request_target`, `push`, `schedule`, `workflow_call` ;
- `permissions: contents: read` ;
- `environment:` présent (`production-patch` / `production-release`) ;
- inputs `app`, `platform`, `track` en `type: choice` ; validation regex de `ref` ;
- aucune interpolation ${{ inputs.* }} / ${{ github.event.inputs.* }} dans un `run:` ;
- absence de `set -x`, `printenv` ;
- `persist-credentials: false` sur les checkouts ;
- présence d'une étape de nettoyage `if: always()` ;
- `--no-codesign` pour le patch iOS ; `USE_SHOREBIRD` et `3.44.9` dans store-release ; absence de `3.50.1` et `--flavor`.
Le script sort en erreur si une règle échoue. Lance-le et rapporte la sortie réelle. Ajoute aussi un cas négatif temporaire (copie modifiée dans /tmp, hors dépôt) pour prouver que le script détecte une violation, et rapporte le résultat.

### F. Traçabilité (règle Papa du 17/12/2026, changement hors ISA)
- Le dépôt n'a pas de `CHANGELOG.md` : ne le crée pas ; ajoute plutôt une courte section « Historique » dans `docs/SHOREBIRD_FASTLANE_CI.md` (quoi, pourquoi, PR à venir), et mentionne les nouveaux workflows dans `README.md` (une ligne).
- La doc sécurité/secrets est `docs/SHOREBIRD_FASTLANE_CI.md`.
- Le test ciblé est `scripts/test_release_workflows_security.sh`.

## Règles d'exécution (obligatoires)
- Tu travailles dans le dépôt cible `LordThiouk/galass-ci`, sur la branche `feat/shorebird-fastlane-workflows` déjà checkout. Ne touche jamais `main`, ne fusionne rien, ne crée aucun tag ni release, ne lance aucun build Codemagic, Shorebird ou store.
- Fais un commit `wip: <étape>` après chaque sous-étape terminée (et au moins toutes les 20 min).
- Dans chaque `rg`, `grep`, `find` ou glob, exclus `node_modules`, `.git`, `dist`, `build`, `.dart_tool`, `ios/Pods`, `vendor`. Arrête-toi après deux recherches vides.
- **Aucun secret ni valeur sensible en dur** (mot de passe, token, clé, contenu .jks/.p8/JSON). Les chemins par défaut locaux déjà présents dans le Fastfile peuvent rester tels quels.
- Ne commite **pas** `task_done.md` ni aucun fichier temporaire, log, lock parasite ou artefact de build. Écris ton résumé dans `/tmp/task_done.md` (hors dépôt). Si le harnais le demande dans le dépôt, signale-le dans le résumé.
- N'utilise **jamais** Flutter `3.50.1`. Si tu dois lancer Flutter, utilise `3.44.8` (ou `3.44.9` si tu documentes ce choix), installé hors du dépôt (ex. `/tmp/flutter-sdk`).
- Ne modifie **pas** `shorebird.yaml` ni `test/shorebird_config_test.dart` (les clés `flavors` `android-production` / `ios-production` y sont verrouillées ; le projet n'a PAS de flavors Flutter : ne passe jamais `--flavor` ni `-t lib/main_prod.dart`).
- Avant de finir : lance `gitleaks` sur la branche si disponible (`gitleaks detect --source . --no-banner --redact` ou `gitleaks git .`), vérifie `git status` propre, et liste dans le résumé les fichiers modifiés + les commandes de test exécutées avec leur sortie réelle (n'invente aucun résultat).

- Exception : ce dépôt est public, donc vérifie en plus avec `gitleaks` qu'aucun secret n'est présent dans les fichiers ajoutés.
