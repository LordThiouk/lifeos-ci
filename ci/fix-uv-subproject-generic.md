# Fix générique : résolution de sous-projet Python/uv dans verify-raw-tests.sh

## Problème observé (prouvé)
Quand `opencode/verify-raw-tests.sh` exécute une commande validée `uv run pytest <subproj>/tests/...` depuis la racine d'un dépôt qui n'a PAS de `pyproject.toml` à la racine mais dans un ou plusieurs sous-dossiers (`<subproj>/pyproject.toml` + `<subproj>/uv.lock`), `uv run` ne trouve aucun projet Python à la racine, ne crée pas le venv du sous-projet et échoue immédiatement avec :
`error: Failed to spawn: pytest — cause: No such file or directory (os error 2)` (`rc=2`).

## Règles absolues
- 100 % générique : AUCUN nom de produit, aucun nom de dossier métier (`api`, `backend`, `tools`, etc.) ni aucune ISC en dur.
- Lecture seule sur le dépôt cible pendant `verify` : ne jamais créer `.venv` ni modifier/créer `uv.lock` dans le dépôt cible (`$dir`).
- Ne pas affaiblir `opencode/test-cmd-validate.sh` ni `env -i` (aucune fuite de secrets ou de variables d'environnement du runner).

## Travail demandé
1. Inspecter `opencode/verify-raw-tests.sh`, `opencode/test-cmd-validate.sh` et les tests existants dans `tests/` (notamment ceux qui testent `verify-raw-tests.sh`).
2. Vérifier sur le runner avec le binaire `uv` installé (`uv run --help` et un test réel dans un dossier temporaire sous `env -i`) comment `uv` cible un projet en sous-dossier tout en gardant le `cwd` à la racine du dépôt cible (pour que les chemins relatifs depuis la racine comme `<subproj>/tests/...` restent valides) :
   - Préférer `UV_PROJECT="<abs_proj_dir>"` si `uv` le supporte en variable d'environnement, sinon injecter `--project "<abs_proj_dir>"` côté exécution (après `validate_test_cmd`, jamais avant).
   - Vérifier si `uv` fonctionne correctement sous `env -i` (cache, certs TLS si résolution réseau nécessaire) sans exposer l'environnement du runner.
3. Implémenter dans `opencode/verify-raw-tests.sh` :
   - Résolution générique du sous-projet `uv` pour une commande commençant par `uv run` quand :
     (a) il n'y a pas de `$dir/pyproject.toml` à la racine, ET
     (b) la commande ne spécifie pas déjà `--project`, `--directory`, `-C` ou `--no-project`.
   - Comment résoudre : parcourir les arguments non-option de la commande qui correspondent à des chemins relatifs sous `$dir` (existant ou dont un ancêtre existe sous `$dir`), remonter vers `$dir` jusqu'au premier dossier contenant `pyproject.toml`.
     - Si tous les chemins résolus pointent vers un même sous-dossier `<rel_proj>`, sélectionner `$dir/$rel_proj`.
     - Si aucun chemin ne résout de `pyproject.toml`, mais qu'il existe exactement un seul `pyproject.toml` dans `$dir` (hors `.git`, `.venv`, `node_modules`), sélectionner ce dossier.
     - Si des chemins pointent vers plusieurs sous-projets différents (ambiguïté), ne pas deviner silencieusement.
   - Isolation par projet :
     - Dériver `UV_PROJECT_ENVIRONMENT` par dossier projet résolu (`$sandbox/uv-venv-<hash>`) quand ce projet n'a pas déjà son propre `.venv`, pour éviter que deux sous-projets d'un même dépôt ne s'écrasent le venv.
     - Activer `UV_FROZEN=1` uniquement si le dossier projet résolu possède effectivement un `uv.lock` (et pas de `.venv` local).
4. Ajouter des tests automatisés dans `tests/` couvrant :
   - projet `uv` à la racine (régression) ;
   - sous-projet `uv` sans `pyproject.toml` à la racine (`uv run pytest <subA>/tests/...`) avec vérification que `$dir` reste propre ;
   - deux sous-projets distincts (un avec `uv.lock`, un sans) → `UV_PROJECT_ENVIRONMENT` distincts et `UV_FROZEN=1` uniquement pour celui qui a `uv.lock` ;
   - commande avec `--project` ou `--no-project` déjà explicite (non surchargée) ;
   - cas ambigu (chemins dans deux sous-projets différents).
5. Exécuter toute la suite de tests (`tests/` et `shellcheck` comme dans le workflow `scripts`) et rapporter les résultats bruts.
6. Ouvrir une PR draft sur `LordThiouk/lifeos-ci` depuis la branche `fix/uv-subproject-generic` vers `main` (NE PAS merger).
