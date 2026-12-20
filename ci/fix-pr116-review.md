# Fix ciblé post-revue sur LordThiouk/lifeos-ci PR #116 (branche fix/uv-subproject-generic)

La revue pré-merge (run 50692134503) sur `220ac834` a rendu `REQUEST_CHANGES` sur 2 points précis (tout le reste est déjà bon et générique). Corriger UNIQUEMENT ces points proprement, sans rien casser :

## 1. Fermer l'évasion par lien symbolique dans `opencode/verify-raw-tests.sh` (lignes 142, 152, 165)
- Dans `uv_resolve_subproject` (et tout helper appelé pour résoudre un sous-projet ou un dossier contenant `pyproject.toml`), canonicaliser le chemin résolu avec `cd -P` / `realpath` et vérifier strictement que le chemin réel reste égal à `$dir_real` ou strictement sous `"$dir_real/"` (`case "$resolved_real" in "$dir_real"|"$dir_real"/*) ;; *) ... ;; esac`).
- Si un lien symbolique (dossier ou `pyproject.toml` symlink) pointe hors de `$dir_real`, le refuser / ne jamais le sélectionner comme projet (fail-closed) afin qu'un symlink versionné ne puisse jamais contourner `UV_PROJECT_ENVIRONMENT` ni pointer vers un `.venv` extérieur.
- Ajouter un test dédié dans `opencode/tests/verify-raw-tests-test.sh` créant un symlink vers un projet extérieur contenant `pyproject.toml` (+ `.venv`) et prouvant que la résolution ne s'évade pas hors de `$dir`.

## 2. Aligner le flag `-C` dans `opencode/test-cmd-validate.sh` (lignes 160–187)
- `verify-raw-tests.sh` (lignes 125–126) reconnaît déjà `-C` comme flag explicite de répertoire `uv`, mais `test-cmd-validate.sh` ne l'accepte pas encore dans la liste blanche `uv run`.
- Accepter `-C <path>` (et `-C=<path>` si `uv` le supporte, avec exactement la même validation stricte de chemin relatif sûr sans `..` ni chemin absolu que `--directory` / `--project`).
- Ajouter des tests ALLOWED et BLOCKED pour `-C` (chemin valide vs `..` / chemin absolu / valeur manquante) dans `opencode/tests/verify-raw-tests-test.sh`.

## 3. Nettoyer le warning/info `SC2015` de `shellcheck`
- Corriger le `SC2015` relevé par `shellcheck` dans `opencode/tests/verify-raw-tests-test.sh` pour que `shellcheck opencode/verify-raw-tests.sh opencode/test-cmd-validate.sh opencode/tests/verify-raw-tests-test.sh` sorte avec `rc=0` sans aucun avertissement ni info.

## Vérification & livraison
- Garder tout 100 % générique (zéro nom de produit ou dossier métier en dur).
- Lancer :
  1. `bash opencode/tests/verify-raw-tests-test.sh`
  2. `bash opencode/tests/isa-features-test.sh`
  3. `shellcheck opencode/verify-raw-tests.sh opencode/test-cmd-validate.sh opencode/tests/verify-raw-tests-test.sh`
- Commiter proprement sur `fix/uv-subproject-generic`, pousser (PR #116 déjà ouverte en brouillon, NE PAS merger) et écrire `task_done.md` avec les preuves brutes.
