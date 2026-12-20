Mission chirurgicale sur la branche `fix/verify-gate-generic` (commit `2020ebde`, PR #114) de `LordThiouk/lifeos-ci` :
Corriger les **3 seuls tests en échec** dans `opencode/tests/isa-features-test.sh` :
- `ko 1c F0 ISC`
- `ko 1d F1 ISC`
- `ko 3c ISC de F2+F2.1`
(actuellement : `résumé : 53 ok, 3 ko`, alors que `verify-raw-tests-test.sh` est déjà à `101 ok, 0 ko` et `verify-workflow-test.sh` à `PASS`).

Règles impératives :
- **100 % générique** : AUCUN nom de produit, AUCUN chemin métier, AUCUNE ISC métier en dur dans les scripts de production.
- **Ne régresse rien** : garde intact le validateur unifié `opencode/test-cmd-validate.sh`, la protection de `run --prompt`, et tous les tests de `verify-raw-tests-test.sh` (101/101) et `verify-workflow-test.sh` (`PASS`).
- **Ne crée pas de PR, ne merge rien, ne pousse pas sur `main`**.

Étapes :
1. Lance `bash opencode/tests/isa-features-test.sh` pour voir la sortie exacte des 3 cas `1c`, `1d`, `3c` et comprendre pourquoi ils échouent (probablement une régression introduite par le diff `699ade2c..2020ebde` dans `opencode/isa-features.sh`).
2. Corrige la cause racine proprement dans `opencode/isa-features.sh` (sans casser aucun test existant ni la gestion du gras `**ISC-**`).
3. Exécute TOUS les tests :
   - `bash opencode/tests/isa-features-test.sh` (doit donner `0 ko`)
   - `bash opencode/tests/verify-raw-tests-test.sh` (doit donner `0 ko`)
   - `bash opencode/tests/verify-workflow-test.sh` (doit donner `PASS`)
   - `shellcheck` sur tous les scripts modifiés
   - la suite complète telle que lancée par `.github/workflows/ci.yml` (`run-all.sh` ou tous les tests shell + opencode).
4. Commite proprement sur `fix/verify-gate-generic` (ex. `fix(isa-features): corrige régression ISC sur 1c/1d/3c`).
5. Affiche dans ta sortie finale : le hash du commit, les lignes corrigées, et les résultats bruts de tous les tests.
