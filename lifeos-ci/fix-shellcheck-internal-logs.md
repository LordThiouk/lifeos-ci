# Fix ShellCheck SC2034 dans opencode/internal-logs.sh

Branche : `fix/internal-logs-and-role-guards` sur `LordThiouk/lifeos-ci`.

Tâche unique et ultra-courte :
1. Dans `opencode/internal-logs.sh` ligne 224, remplace `for i in 1 2; do` par `for _ in 1 2; do` (correction de l'avertissement ShellCheck SC2034 : `i appears unused`).
2. Vérifie uniquement avec :
   - `shellcheck -x opencode/*.sh targets/*.sh`
   - `bash opencode/tests/internal-logs-test.sh`
   - `bash opencode/tests/role-guards-test.sh`
   (Ne lance PAS toute la suite `run-all.sh`.)
3. Si `shellcheck` signale un autre avertissement dans les fichiers ajoutés/modifiés sur cette branche, corrige-le aussi.
4. Fais un commit propre sur `fix/internal-logs-and-role-guards` et termine immédiatement.
