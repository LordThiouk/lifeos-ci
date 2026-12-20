# Revue pré-merge en lecture seule : LordThiouk/lifeos-ci PR #116 (HEAD 220ac83499a507a70ed8f42de0bd136184157d0b)

## Règles strictes
- Mode LECTURE SEULE absolu : ne modifier aucun fichier, ne créer aucun commit, ne rien pousser, ne rien poster publiquement sur GitHub (aucun commentaire de PR, aucune review GitHub).
- Écrire le rapport final uniquement dans `task_done.md` en commençant par `APPROVE` ou `REQUEST_CHANGES` (en plus du JSON/format attendu par le runner).

## Points obligatoires à vérifier sur `origin/main..HEAD` (`220ac83499a507a70ed8f42de0bd136184157d0b`)
1. **Généricité absolue** : aucun nom de produit (`antenly`, `galass`, etc.), aucun nom de dossier métier (`api`, `backend`, `tools`, etc.), aucune ISC en dur dans `opencode/verify-raw-tests.sh`, `opencode/test-cmd-validate.sh` ni dans les tests.
2. **Sécurité & liste blanche (`opencode/test-cmd-validate.sh` et `verify-raw-tests.sh`)** :
   - Les changements dans `test-cmd-validate.sh` (+31/-19) n'ouvrent-ils aucune faille d'injection, de traversée de chemin (`..`, chemins absolus), d'exécution arbitraire ou de contournement de la liste blanche ?
   - `env -i` reste-t-il étanche (aucune fuite de secrets/variables du runner) ?
   - La résolution de sous-projet `uv` ne peut-elle jamais sortir de `$dir` (symlinks, `..`, chemins absolus) ?
3. **Justesse fonctionnelle (`uv` en sous-dossier)** :
   - Sur un dépôt sans `pyproject.toml` à la racine mais avec `<subA>/pyproject.toml` + `<subA>/uv.lock`, une commande `uv run pytest <subA>/tests/test_x.py` résout-elle bien `<subA>` tout en gardant le `cwd` à la racine (pour que `<subA>/tests/test_x.py` existe), avec un `UV_PROJECT_ENVIRONMENT` isolé dans `$sandbox` et `UV_FROZEN=1` uniquement si `<subA>/uv.lock` existe ?
   - Sur un dépôt avec deux sous-projets distincts (`<subA>` avec `uv.lock`, `<subB>` sans `uv.lock`), les venvs sont-ils bien séparés et `UV_FROZEN=1` appliqué uniquement à `<subA>` ?
   - Les flags explicites (`--project`, `--directory`, `-C`, `--no-project`) sont-ils respectés sans surcharge ?
   - Les cas ambigus (chemins appartenant à deux sous-projets différents) sont-ils gérés proprement (pas de devinette silencieuse) ?
   - Aucun `.venv` ni `uv.lock` créé ou laissé sale dans `$dir` (lecture seule cible).
4. **Preuves mécaniques** :
   - Lancer `bash opencode/tests/verify-raw-tests-test.sh`, `bash opencode/tests/isa-features-test.sh` et `shellcheck opencode/verify-raw-tests.sh opencode/test-cmd-validate.sh opencode/tests/verify-raw-tests-test.sh` et rapporter les résultats bruts.
5. **Verdict clair** : `APPROVE` si tout est propre, sûr, générique et complet ; sinon `REQUEST_CHANGES` avec liste exacte fichier:ligne des points bloquants.
