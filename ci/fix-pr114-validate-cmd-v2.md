# Tâche : Corriger les 3 blocages de revue sur `opencode/test-cmd-validate.sh` (PR #114)

Branche cible : `fix/verify-gate-generic` sur `LordThiouk/lifeos-ci`.
Contrainte absolue : **100 % générique** (aucun nom de produit, aucun chemin métier, aucune ISC en dur, aucun secret). Ne jamais toucher `main`, ne pas merger la PR #114.

## Contexte
La revue pré-merge sur `2020ebde` a renvoyé `REQUEST_CHANGES` pour 3 blocages précis dans `opencode/test-cmd-validate.sh` (+ 1 test non discriminant dans `opencode/tests/verify-raw-tests-test.sh`).

## 1. Blocages à corriger dans `opencode/test-cmd-validate.sh`

### 1.1 Options et chemins entre guillemets
- Actuellement `read -r -a` conserve les guillemets, donc `tok_abs` et les checks `-*` / `--*` testent le token brut.
- Résultat : `pytest "-p" evil`, `pytest "-pfoo"`, `pytest "-o" addopts=-pfoo`, `pytest "--rootdir=/tmp"`, `pytest "/etc/passwd"`, `go test "-toolexec=x" ./pkg` passent tous (`rc=0`), y compris via `run --prompt` (`opencode/verify-raw-tests.sh:129`).
- **Correction attendue** : déquoter proprement chaque token (guillemets simples ou doubles entourant le token ou une valeur `--opt="/tmp"`, `-p"foo"`, `'/etc/passwd'`) AVANT `tok_abs`, AVANT le test de traversée `..` et AVANT le classement option/argument (ou rejeter tout token d'option/chemin contenant des guillemets non sûrs). Tous les exemples ci-dessus doivent retourner non-zéro.

### 1.2 Validation de la valeur de `uv run --directory`
- Actuellement `opencode/test-cmd-validate.sh:67-75` saute la valeur de `--directory` sans appliquer `tok_abs` ni le contrôle `..`.
- **Correction attendue** : valider la valeur (après déquotage) pour les deux formes `uv run --directory <val>` et `uv run --directory=<val>` :
  - `uv run --directory /tmp pytest`, `uv run --directory=/tmp pytest`, `uv run --directory "/tmp" pytest`, `uv run --directory ../other pytest` -> **BLOCKED**.
  - Un sous-dossier relatif sûr comme `uv run --directory backend pytest` ou `uv run --directory=backend pytest` -> **ALLOWED**.

### 1.3 Généricité pour les commandes de test légitimes
- Remplacer le refus global de toute sous-chaîne `..` par un contrôle de **segment de chemin** `..` (bloquer `..`, `../...`, `.../..`, `.../../...`, mais autoriser le motif Go `./...` et `./pkg/...`).
- Autoriser les lanceurs PHPUnit légitimes : `./vendor/bin/phpunit`, `php vendor/bin/phpunit`, `phpunit`.
- Autoriser par lanceur une liste blanche explicite d'options bénignes (tout en continuant de bloquer strictement les options dangereuses comme `-p`, `-o`, `--rootdir`, `--junitxml`, `--bootstrap`, `-r`, `--require`, `-toolexec`, `-e`, `--eval`, `-c`, `--config`, etc.) :
  - `pytest` : `-v`, `-vv`, `-q`, `-s`, `-x`, `--maxfail=<N>`, `-k <expr>`, `-m <expr>`, `--tb=<mode>`, `--no-header`
  - `cargo test` : `--all`, `--workspace`, `--release`, `--lib`, `--bins`, `--tests`, `--doc`, `--no-fail-fast`, `-p <pkg>`, `--package <pkg>`, `--package=<pkg>`
  - `go test` : `-v`, `-race`, `-short`, `-count=<N>`, `-run <regex>`, `-run=<regex>`, `-timeout <dur>`, `-timeout=<dur>`, ainsi que `./...` et `./<relpath>/...`
  - `bun test` / `vitest` / `jest` : `--coverage`, `--bail`, `--verbose`, `--run`, `-t <name>`
  - `flutter test` : `--coverage`, `--reporter <r>`, `--reporter=<r>`, `--name <n>`, `--plain-name <n>`
  - `phpunit` / `php artisan test` / `php vendor/bin/phpunit` / `./vendor/bin/phpunit` : `--filter <name>`, `--filter=<name>`, `--stop-on-failure`, `--testdox`, `--testsuite <name>`, `--testsuite=<name>`
- Toute valeur d'option autorisée doit aussi passer le déquotage + contrôle `tok_abs` + contrôle segment `..` (et jamais autoriser `--opt=/tmp` ni `--opt=../x`).

## 2. Tests de non-régression à ajouter / vérifier
- Vérifier `opencode/tests/verify-raw-tests-test.sh:252` : maintenant que `./...` est autorisé, `go test -toolexec=evil ./...` est vraiment bloqué par la politique d'options (cas discriminant).
- Ajouter des tests dans `opencode/tests/verify-raw-tests-test.sh` et `opencode/tests/isa-features-test.sh` couvrant :
  - **BLOCKED** : `pytest "-p" evil`, `pytest "-pfoo"`, `pytest "-o" addopts=-pfoo`, `pytest "--rootdir=/tmp"`, `pytest "/etc/passwd"`, `go test "-toolexec=x" ./pkg`, `uv run --directory /tmp pytest`, `uv run --directory=/tmp pytest`, `uv run --directory "/tmp" pytest`, `uv run --directory ../other pytest`, `pytest --maxfail=1 --rootdir=/tmp`, `go test -v ../pkg`.
  - **ALLOWED** : `pytest -v`, `pytest -q`, `pytest --maxfail=1`, `cargo test --all`, `cargo test --release`, `bun test --coverage`, `flutter test --coverage`, `go test -v ./pkg`, `go test ./...`, `go test ./pkg/...`, `./vendor/bin/phpunit`, `php vendor/bin/phpunit`, `phpunit --filter Foo`, `uv run --directory sub pytest`, `uv run --directory=sub pytest`.

## 3. Vérification obligatoire avant commit
Exécuter et inclure les résultats bruts dans `/tmp/task_done.md` :
1. `bash opencode/tests/verify-raw-tests-test.sh`
2. `bash opencode/tests/isa-features-test.sh`
3. `bash opencode/tests/verify-workflow-test.sh`
4. `shellcheck opencode/test-cmd-validate.sh opencode/isa-features.sh opencode/verify-raw-tests.sh`

Committer proprement sur `fix/verify-gate-generic` (message clair, ex. `fix(validate-cmd): harden quoted tokens, uv --directory, and generic runner flags`) et pousser.
