# Tâche : Corriger le double en-tête Authorization sur Fastlane Match iOS (`galass-ci`)

## Contexte et erreur prouvée
Lors des deux runs `store-release.yml` du 20/12/2026 (`50667826426` Rider `v1.1.4` et `50667830604` Driver `v1.2.4+65`), le job `release-ios` échoue à l'étape `Run Fastlane iOS release` quand Fastlane `match` clone `LordThiouk/galass-certificates` :
```
remote: Duplicate header: "Authorization"
fatal: unable to access 'https://github.com/LordThiouk/galass-certificates/': The requested URL returned error: 400
[!] Error cloning certificates repo, please make sure you have read access to the repository you want to use
```

Cause identifiée dans `.github/workflows/store-release.yml` (étape `Configure ephemeral Git auth for certificates`) :
le step exporte À LA FOIS `MATCH_GIT_BASIC_AUTHORIZATION=$AUTH_B64` ET `GIT_CONFIG_COUNT=1` / `GIT_CONFIG_KEY_0=http.https://github.com/.extraheader` / `GIT_CONFIG_VALUE_0=AUTHORIZATION: basic $AUTH_B64` dans `$GITHUB_ENV`.
Fastlane `match` injecte déjà l'en-tête `Authorization: Basic` via `MATCH_GIT_BASIC_AUTHORIZATION`, ce qui crée un doublon avec `http.https://github.com/.extraheader`.

## Objectifs
1. **Corriger `.github/workflows/store-release.yml`** (et vérifier `.github/workflows/shorebird-patch.yml` s'il a le même bloc) :
   - Dans l'étape `Configure ephemeral Git auth for certificates`, garder `MATCH_GIT_BASIC_AUTHORIZATION=$AUTH_B64` (avec `::add-mask::`), et supprimer l'export simultané de `GIT_CONFIG_COUNT` / `GIT_CONFIG_KEY_0` / `GIT_CONFIG_VALUE_0` qui provoque le doublon d'en-tête `Authorization`.
   - Vérifier l'étape de nettoyage (`Cleanup`) pour qu'elle reste propre et cohérente.
   - Ne PAS toucher aux autres règles de sécurité (`persist-credentials: false`, `permissions`, `environment`, `flutter-version: latest`, `allow_diffs`, interdiction de `3.44.9`, etc.).
2. **Verrouiller par un test dans `scripts/test_release_workflows_security.sh`** :
   - Ajouter une vérification qui garantit qu'un workflow n'exporte PAS à la fois `MATCH_GIT_BASIC_AUTHORIZATION` et `GIT_CONFIG_KEY_0=http.https://github.com/.extraheader` dans le même job (pour empêcher toute régression `Duplicate header: "Authorization"`).
   - Garder toutes les vérifications existantes (dont l'interdiction stricte du dossier `docs/`).
3. **Règles absolues du dépôt public `LordThiouk/galass-ci`** :
   - **AUCUN dossier `docs/`** ne doit exister dans ce dépôt.
   - **Aucun secret** en dur, aucune donnée sensible.
   - Ne touche qu'aux fichiers nécessaires (`.github/workflows/store-release.yml`, éventuellement `.github/workflows/shorebird-patch.yml` si concerné, `scripts/test_release_workflows_security.sh`, et `CHANGELOG.md` s'il existe).
   - Exclure `.git` et tout dossier de dépendances de tes recherches (`rg --glob '!.git'`), arrêter après 2 passes vides.

## Vérifications obligatoires avant commit
- Valider la syntaxe YAML de tous les workflows (avec `python3 -c 'import yaml; ...'` si PyYAML dispo).
- Lancer `bash -n scripts/test_release_workflows_security.sh`.
- Lancer `bash scripts/test_release_workflows_security.sh` et vérifier qu'il sort avec code 0.
- Faire un commit propre sur la branche `fix/ios-match-auth-header` (jamais sur `main`).

## Sortie attendue (`/tmp/task_done.md`)
Première ligne : `{"status":"pass"}` (ou `{"status":"fail"}` si blocage), suivi d'un court résumé factuel des fichiers modifiés et des commandes réellement exécutées avec leurs codes de retour.
