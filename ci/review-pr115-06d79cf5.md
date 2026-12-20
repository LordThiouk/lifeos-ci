# Revue pré-merge (LECTURE SEULE) — PR #115 (`lifeos-ci`, commit `06d79cf5`)

## Règles absolues
- **STRICTEMENT EN LECTURE SEULE** : ne modifie AUCUN fichier suivi, ne fais AUCUN commit, ne pousse RIEN, ne publie AUCUN commentaire sur GitHub, ne merge RIEN.
- Rédige le rapport complet dans `/tmp/task_done.md` avec `{"status":"pass"}` sur la toute première ligne (si la revue a été exécutée jusqu'au bout), puis immédiatement :
  - `VERDICT: APPROVE` ou `VERDICT: REQUEST_CHANGES`
  - **Critiques (bloquants avant merge)**
  - **Avertissements (non bloquants)**
  - **Points validés (preuves brutes)**

## Checklist ciblée à vérifier sur `06d79cf5` (avec preuves exécutées)
1. **Vérification réelle de `UV_VERSION` et `UV_SHA256`** dans `.github/workflows/_agent-run.yml` :
   - Extraire l'URL exacte de téléchargement de `uv`, la version `UV_VERSION` et le hash `UV_SHA256` dans `_agent-run.yml`.
   - Télécharger réellement l'archive dans `/tmp/uv-verify-test/` (dossier temporaire hors dépôt), vérifier `sha256sum -c`, extraire et exécuter `uv --version`. Si le téléchargement retourne 404 ou si `sha256sum` échoue, c'est un **CRITIQUE BLOQUANT (`REQUEST_CHANGES`)** — donner la vraie dernière release stable `astral-sh/uv` et son vrai SHA-256 pour `x86_64-unknown-linux-gnu` (ou l'archive cible utilisée) afin de corriger proprement.
2. **Passage de `PATH` et exécution en `READ_ONLY_TARGET=true`** :
   - Vérifier comment `_agent-run.yml` installe `uv` et où il le place par rapport au `PATH` de `opencode/verify-raw-tests.sh` (vérifier qu'un job `verify` ne rencontrera plus `uv: command not found` ni de crash d'écriture `.venv` dans un dépôt en lecture seule, ni de pollution `git status` dans le dépôt cible).
   - Vérifier le cas où `pyproject.toml` / `uv.lock` est dans un sous-dossier vs à la racine, et le cas d'un dépôt sans Python/`uv` (aucun coût ni casse).
3. **100 % générique et sécurité** :
   - Vérifier l'absence de tout nom de produit, chemin métier, ISC en dur ou secret dans tout le diff `origin/main...HEAD`.
   - Vérifier qu'aucun contournement de sécurité n'a été introduit dans `opencode/verify-raw-tests.sh` (variables d'env, `PATH`, `validate_test_cmd`).
4. **Suites de tests et lint** :
   - Exécuter `bash opencode/tests/verify-raw-tests-test.sh`, `bash opencode/tests/isa-features-test.sh`, `bash opencode/tests/verify-workflow-test.sh`, et `shellcheck` sur les scripts modifiés.
   - Nettoyer `/tmp/uv-verify-test/` et vérifier que `git status --short` est totalement vide en fin de revue.
