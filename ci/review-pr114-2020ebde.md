Mission : REVUE PRÉ-MERGE FINALE EN LECTURE SEULE (grille `github-code-review`) du commit `2020ebde` sur `fix/verify-gate-generic` (PR #114 de `LordThiouk/lifeos-ci`), en vérifiant spécifiquement que TOUS les points du précédent `REQUEST_CHANGES` (sur `699ade2c`) ont été proprement corrigés sans nouvelle régression.

Règles impératives :
- **STRICTEMENT EN LECTURE SEULE** : ne modifie AUCUN fichier, ne fais AUCUN commit, ne pousse rien, ne publie AUCUN commentaire ni revue sur GitHub, ne merge rien.
- Sois rapide et chirurgical : lis `git diff 699ade2c..HEAD` (+ `opencode/test-cmd-validate.sh` en entier) et vérifie `git diff origin/main..HEAD --stat`. Ne relance PAS toute la suite lente `run-all.sh` (la CI GitHub `50672045794` est déjà 100 % verte sur `2020ebde`).

Checklist obligatoire :
1. **Validateur unifié `opencode/test-cmd-validate.sh`** :
   - Est-il bien l'unique source de vérité appelée à la fois par `opencode/isa-features.sh` et `opencode/verify-raw-tests.sh` ?
   - La liste blanche d'options par lanceur bloque-t-elle bien tous les contournements (`--bootstrap=`, `-pfoo`, `-o addopts`, `--rootdir=/tmp`, `--junitxml=/tmp`, `-r`/`--require`, `-toolexec=`, `--opt=/...`, `--opt=../`, substitution shell, redirections) ?
   - Reste-t-elle suffisamment générique pour ne pas bloquer des commandes légitimes standards (`pytest`, `bun test`, `phpunit`, `go test`, `flutter test`, `cargo test`, etc.) ?
2. **Protection de `run --prompt`** :
   - `opencode/verify-raw-tests.sh` valide-t-il bien aussi les commandes issues de `run --prompt` (aucun contournement) ?
3. **Règle 100 % générique & sécurité** :
   - Aucun nom de produit, chemin métier ou ISC métier en dur dans les scripts ou workflows de production ; aucune fuite de secret / `ISA_STAMP_KEY`.
4. **Tests ajoutés** :
   - Vérifie que les tests de non-régression ajoutés dans `verify-raw-tests-test.sh`, `isa-features-test.sh` et `verify-workflow-test.sh` testent réellement ce qu'ils prétendent tester.

Format de sortie final attendu (concis, en français, avec `fichier:ligne`) :
- **Verdict** : `APPROVE` ou `REQUEST_CHANGES` (en première ligne)
- **Critique** (bloquants avant merge, ou « Aucun »)
- **Avertissements** (ou « Aucun »)
- **Suggestions** (non bloquantes)
- **Points validés**
