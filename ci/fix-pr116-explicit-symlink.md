# Fix ciblé final : canonicalisation symlink des options explicites uv (--directory / -C / --project) sur PR #116

Sur la branche `fix/uv-subproject-generic` (HEAD `a8abd55f`), `opencode/verify-raw-tests.sh` canonicalise déjà les chemins implicites, mais `uv_resolve_subproject` (lignes ~148-155) sort tôt quand `--directory`, `-C` ou `--project` est présent, sans vérifier que la cible de cette option explicite reste bien à l'intérieur de `$dir_real` après résolution des liens symboliques.

## Travail demandé (strictement ciblé, 100 % générique)
1. Dans `opencode/verify-raw-tests.sh` :
   - Quand une commande `uv run` passe explicitement `--directory <path>`, `--directory=<path>`, `-C <path>`, `-C=<path>`, `--project <path>` ou `--project=<path>` :
     - Canonicaliser le chemin cible (`cd -P` / `realpath`) et vérifier qu'il est égal à `$dir_real` ou strictement sous `"$dir_real/"`.
     - Si le chemin (ou un symlink qu'il traverse, ou le `pyproject.toml` ciblé) pointe hors de `$dir_real`, refuser la commande (fail-closed, `BLOCK` / `rc=1`, ne jamais exécuter `uv run` vers un chemin hors du dépôt cible).
     - Si le chemin est valide et reste sous `$dir_real`, l'utiliser comme dossier projet effectif pour isoler `UV_PROJECT_ENVIRONMENT` (si ce sous-projet n'a pas déjà son propre `.venv` réel sous `$dir_real`) et pour décider `UV_FROZEN=1` (uniquement si ce dossier contient un `uv.lock` réel sous `$dir_real`).
2. Dans `opencode/tests/verify-raw-tests-test.sh` :
   - Ajouter des tests dédiés prouvant que :
     - `uv run --directory <symlink_hors_depot> pytest`, `uv run -C <symlink_hors_depot> pytest` et `uv run --project <symlink_hors_depot> pytest` sont bloqués (fail-closed, ne sortent jamais de `$dir`).
     - `uv run --directory <sub_valide> pytest` / `-C <sub_valide>` / `--project <sub_valide>` dans `$dir` fonctionnent et isolent `UV_PROJECT_ENVIRONMENT` proprement.
3. Lancer et vérifier :
   - `bash opencode/tests/verify-raw-tests-test.sh`
   - `bash opencode/tests/isa-features-test.sh`
   - `shellcheck opencode/verify-raw-tests.sh opencode/test-cmd-validate.sh opencode/tests/verify-raw-tests-test.sh` (rc=0 sans warning ni info)
4. Commiter proprement sur `fix/uv-subproject-generic`, pousser sur la PR #116 (NE PAS merger) et écrire `task_done.md` avec les preuves brutes.
