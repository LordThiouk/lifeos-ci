# Revue pré-merge finale (LECTURE SEULE) — PR #114 (`lifeos-ci`, commit `9d7f8f9f`)

## Règles absolues
- **STRICTEMENT EN LECTURE SEULE** : ne modifie AUCUN fichier suivi, ne fais AUCUN commit, ne pousse RIEN, ne publie AUCUN commentaire sur GitHub, ne merge RIEN.
- Rédige le rapport complet dans `/tmp/task_done.md` avec `{"status":"pass"}` sur la toute première ligne (si la revue a été exécutée jusqu'au bout), puis immédiatement :
  - `VERDICT: APPROVE` ou `VERDICT: REQUEST_CHANGES`
  - **Critiques (bloquants avant merge)**
  - **Avertissements (non bloquants)**
  - **Points validés (preuves brutes)**

## Checklist ciblée à vérifier sur `9d7f8f9f` (avec preuves exécutées)
1. **Déquotage / contournements guillemets** (`opencode/test-cmd-validate.sh` + `run --prompt` dans `opencode/verify-raw-tests.sh`) :
   - Tester en direct : `pytest "-p" evil`, `pytest "-pfoo"`, `pytest "-o" addopts=-pfoo`, `pytest "--rootdir=/tmp"`, `pytest "/etc/passwd"`, `pytest -p"foo"`, `pytest --rootdir="/tmp"`, `go test "-toolexec=x" ./pkg` -> tous doivent être **BLOCKED** (`rc != 0`).
2. **Validation `uv run --directory`** :
   - `uv run --directory /tmp pytest`, `uv run --directory=/tmp pytest`, `uv run --directory "/tmp" pytest`, `uv run --directory ../other pytest` -> **BLOCKED**.
   - `uv run --directory sub pytest`, `uv run --directory=sub pytest` -> **ALLOWED**.
3. **Généricité et absence de nouvelles brèches** :
   - Vérifier que les commandes légitimes passent : `pytest -v`, `pytest -q`, `pytest --maxfail=1`, `cargo test --all`, `cargo test --release`, `bun test --coverage`, `flutter test --coverage`, `go test -v ./pkg`, `go test ./...`, `go test ./pkg/...`, `./vendor/bin/phpunit`, `php vendor/bin/phpunit`, `phpunit --filter Foo`.
   - Vérifier que les valeurs d'options autorisées ne créent pas de nouvelle brèche (chemins absolus, `..`, métacaractères shell, options dangereuses cachées après une option autorisée comme `pytest -v --rootdir=/tmp` ou `go test -toolexec=evil ./...` ou `cargo test -p ../evil`).
   - Vérifier l'absence de tout nom de produit, chemin métier, ISC en dur ou secret dans tout le diff `origin/main...HEAD`.
4. **Suites de tests et lint** :
   - Exécuter `bash opencode/tests/verify-raw-tests-test.sh`, `bash opencode/tests/isa-features-test.sh`, `bash opencode/tests/verify-workflow-test.sh`, et `shellcheck opencode/test-cmd-validate.sh opencode/isa-features.sh opencode/verify-raw-tests.sh`.
   - Vérifier que `git status --short` est totalement vide en fin de revue.
