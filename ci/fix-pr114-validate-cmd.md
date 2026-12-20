Mission : Corriger sur la branche `fix/verify-gate-generic` (PR #114) de `LordThiouk/lifeos-ci` tous les points bloquants et avertissements de la revue pré-merge (verdict `REQUEST_CHANGES` du run `50664390656`).

Règles impératives :
- **100 % générique** : AUCUN nom de produit, AUCUN chemin métier, AUCUNE ISC métier en dur.
- **Uniquement dans `LordThiouk/lifeos-ci`** : ne touche pas à `LordThiouk/lifeos`.
- **Ne crée pas de PR, ne merge rien, ne pousse pas sur `main`**. Commite proprement sur `fix/verify-gate-generic` uniquement.

Corrections obligatoires :
1. **CRITIQUE — Liste blanche stricte d'options dans `validate_test_cmd` (`opencode/verify-raw-tests.sh:55,58-63` et `opencode/isa-features.sh:513-518`)** :
   - Unifier la validation en **une seule source de vérité** (un seul validateur partagé, appelé à la fois par `isa-features.sh` lors de `test-cmds` et par `verify-raw-tests.sh` lors de `validate-cmd` / `run` — zéro duplication).
   - Parser la commande token par token (après découpage), et :
     a) Refuser tout chemin absolu ou remontée de répertoire, **y compris dans la valeur d'une option** (`--opt=/...`, `--opt=../`, `-o/...`, `=/...`, `=../`, etc.).
     b) Remplacer la liste noire par une **liste blanche stricte d'options par lanceur** (ex. `pytest`, `phpunit`, `bun test`, `go test`, `flutter test`, `cargo test`, `npm/pnpm/yarn/vitest/jest`, etc. — tout ce que la suite existante accepte légitimement), et rejeter toute option `-*` (y compris options courtes collées comme `-pfoo`, `-cfoo`) qui n'est PAS explicitement autorisée.
     c) Vérifier explicitement que TOUS ces contournements sont refusés (`BLOCK` / exit non-zéro) :
        - `phpunit --bootstrap=/tmp/x tests`
        - `phpunit --bootstrap=evil.php tests`
        - `pytest -pfoo`
        - `pytest -o addopts=-pfoo`
        - `pytest --rootdir=/tmp/x`
        - `pytest --junitxml=/tmp/x tests`
        - `bun test -r evil.ts`
        - `go test -toolexec=evil ./pkg`
        - `go test -toolexec=evil ./...`
        - tout `-r` / `--require` / `--setupFiles*` / `--preload` / `-c` / `--config` dangereux.
2. **AVERTISSEMENT 1 — Rétrocompatibilité `run --prompt` (`opencode/verify-raw-tests.sh:126-144,160-173`)** :
   - Faire passer aussi les commandes issues de `run --prompt` par `validate_test_cmd` (zéro contournement possible).
3. **AVERTISSEMENT 2 — Tests de non-régression complets** :
   - Ajouter dans `opencode/tests/verify-raw-tests-test.sh` tous les cas de contournement ci-dessus (chacun doit être rejeté) + un test vérifiant que `run --prompt` rejette aussi une commande non autorisée.
   - Ajouter dans `opencode/tests/isa-features-test.sh` des tests pour `test-cmds` en erreur / feature absente / commande rejetée par le validateur unifié.
   - Ajouter dans `opencode/tests/verify-workflow-test.sh` une assertion vérifiant le `--repo` absolu dans `.github/workflows/fr-sign-verify.yml:136-137`.
4. **SUGGESTIONS MINEURES (si propre et rapide)** :
   - Plafonner ou documenter `verify_raw_timeout_minutes` par rapport au timeout de job (`_agent-run.yml:157,297`).
   - Nettoyer ou documenter `--repo` inutilisé dans `cmd_test_cmds` (`isa-features.sh:598-611`).

Avant de conclure :
1. Exécute `opencode/tests/isa-features-test.sh`, `opencode/tests/verify-raw-tests-test.sh`, `opencode/tests/verify-workflow-test.sh`, `shellcheck`, et la suite complète définie dans `.github/workflows/ci.yml` (`run-all.sh` ou équivalent) : 0 échec requis.
2. Vérifie `git status` et `git diff origin/main --stat` : propre, minimal, zéro fichier temporaire, zéro nom de produit ou d'ISC métier.
3. Fais un commit propre sur `fix/verify-gate-generic` (ex. `fix(verify): liste blanche stricte d'options unifiée et protection run --prompt`).
4. Affiche dans ta sortie finale : le hash du commit, la liste des fichiers modifiés, et les résultats bruts exacts de chaque test exécuté.
