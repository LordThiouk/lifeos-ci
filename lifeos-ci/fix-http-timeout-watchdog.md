# Correctif générique : timeout HTTP court opencode + watchdog silence-watch.sh

## Contexte
Les runs `isa-pipeline` échouent systématiquement en timeout 40 min (`rc=124`) après 3 coupures `Silence 180s` identiques sur tous les modèles gratuits en tête de chaîne (`deepseek`, `subq`, `mimo`).
Cause prouvée :
1. `opencode/config/opencode.json` fixe `provider.opencode.options.timeout` à `2400000` ms (40 min), et `.github/workflows/_agent-run.yml` ne fusionne que `.agent` dans `$RUNNER_TEMP/oc/opencode.json`. Aucun timeout HTTP court ne réveille donc une requête LLM figée avant le watchdog.
2. `opencode/silence-watch.sh` utilise `sec=180` et tue `opencode` via `kill -TERM/-KILL` puis un `pkill -KILL -f '(^|[ /])opencode run '` global, ce qui coupe brutalement les modèles (y compris `deepseek`) au lieu de laisser un timeout HTTP propre déclencher un retry ou une bascule `quota.sh next`.

## Règles strictes
- Correctif 100 % générique (aucun nom de produit, de dépôt métier ou d'ISC).
- **Ne PAS changer l'ordre des modèles dans `models.txt`** (`deepseek` reste en tête).
- Travaille uniquement sur la branche `fix/http-timeout-silence-watchdog`. Ne touche jamais `main`, ne merge jamais la PR.

## Travail demandé
1. Lis `.github/workflows/_agent-run.yml` (autour de la génération de `$RUNNER_TEMP/oc/opencode.json`), `opencode/config/opencode.json`, `opencode/silence-watch.sh`, et tous les tests existants associés dans `LordThiouk/lifeos-ci`.
2. **Timeout HTTP court** :
   - Aligne `provider.opencode.options.timeout` sur un timeout HTTP court (par exemple `120000` ms = 120 s) dans `opencode/config/opencode.json` ET assure-toi que `.github/workflows/_agent-run.yml` fusionne bien `provider` (ou injecte ce timeout HTTP) dans `$RUNNER_TEMP/oc/opencode.json` au lieu de ne copier que `.agent`.
   - Vérifie que le schéma JSON généré reste valide pour `opencode`.
3. **Watchdog `opencode/silence-watch.sh`** :
   - Relève la valeur par défaut de `silence_seconds` à `360` s (au-dessus du timeout HTTP de 120 s + retries, pour éviter de tuer une réflexion ou un retry légitime).
   - Supprime le `pkill -KILL -f '(^|[ /])opencode run '` global : termine uniquement le PID surveillé (et ses enfants / groupe de processus) proprement.
4. **Tests et vérifications** :
   - Lance les tests existants du dépôt (`bash`/pytest/shellcheck/actionlint ou suite présente dans le repo).
   - Ajoute ou mets à jour un test ciblé vérifiant : (a) la présence du timeout HTTP court dans la config `opencode.json` générée par `_agent-run.yml`, et (b) l'absence du `pkill -KILL -f 'opencode run '` global et la nouvelle valeur par défaut dans `opencode/silence-watch.sh`.
5. Commite proprement sur `fix/http-timeout-silence-watchdog`, pousse la branche, et ouvre une PR claire vers `main` (sans la merger) résumant le diagnostic, les changements et les preuves de tests.
