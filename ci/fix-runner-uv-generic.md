# Tâche : Support générique de `uv` sur le runner `lifeos-ci` (verify & OpenCode)

Branche cible : `fix/runner-uv-generic` sur `LordThiouk/lifeos-ci`.
Contrainte absolue : **100 % générique** (aucun nom de produit, aucun chemin métier, aucune ISC en dur, aucun secret). Ne jamais toucher `main`.

## Problème constaté
Lorsqu'un dépôt cible utilise `uv` (ex. `uv run pytest ...`) dans ses commandes de test vérifiées par la porte `verify` (`opencode/verify-raw-tests.sh run` appelé depuis `.github/workflows/_agent-run.yml`), l'exécution échoue systématiquement avec :
`bash: line 1: uv: command not found` (`rc=127`).

## Investigations obligatoires dans le dépôt
1. Lis `.github/workflows/_agent-run.yml` et `opencode/verify-raw-tests.sh` (ainsi que tout script d'installation d'outils existant) :
   - Comment sont installés et épinglés les outils du runner (`bun`, `age`, `gitleaks`, etc.) ? Respecte strictement la même politique de sécurité (action épinglée par SHA complet ou binaire officiel avec sha256 vérifié).
   - Quel `PATH` et quelles variables d'environnement voit `verify-raw-tests.sh run` lorsqu'il exécute chaque commande ? Si `verify-raw-tests.sh` réinitialise `PATH` (ex. `/usr/local/bin:/usr/bin:/bin`), assure-toi que `uv` est accessible dans ce `PATH` (ex. installé dans `/usr/local/bin` ou dossier explicitement conservé).
   - Vérifie aussi ce qui se passe quand `READ_ONLY_TARGET=true` : `uv run` tente de créer/synchroniser `.venv` dans le répertoire cible. Assure-toi que cela fonctionne proprement sans salir le git du dépôt cible (ex. `UV_PROJECT_ENVIRONMENT` vers un dossier temporaire `$RUNNER_TEMP/uv-venv` ou équivalent générique si `uv.lock` / `pyproject.toml` est présent), et sans casser les dépôts qui ont déjà un `.venv` ou pas de `uv`.
2. Détection 100 % générique :
   - Détecte automatiquement si le dépôt cible utilise `uv` (présence de `uv.lock` ou `pyproject.toml` à la racine ou dans un sous-dossier, ou présence de `uv ` dans les commandes extraites) sans jamais citer aucun nom de projet ou de sous-dossier métier en dur.

## Tests & vérifications obligatoires
- Ajoute ou mets à jour des tests unitaires dans `opencode/tests/` couvrant le bon passage de `PATH` / `uv` dans `verify-raw-tests.sh` (et la non-régression).
- Exécute et mets les sorties brutes dans `/tmp/task_done.md` (avec `{"status":"pass"}` sur la toute première ligne) :
  1. `actionlint` (si disponible)
  2. `shellcheck` sur tous les scripts modifiés
  3. `bash opencode/tests/verify-raw-tests-test.sh`
  4. `bash opencode/tests/isa-features-test.sh`
  5. `bash opencode/tests/verify-workflow-test.sh`
- Committe proprement sur `fix/runner-uv-generic` (message clair, ex. `fix(runner): install pinned uv generically for Python/uv target repos`) et pousse.
