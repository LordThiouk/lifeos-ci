Mission : REVUE DE CODE PRÉ-MERGE EN LECTURE SEULE (suivant la checklist `github-code-review`) de la branche `fix/verify-gate-generic` (commit `699ade2c`, PR #114) de `LordThiouk/lifeos-ci` par rapport à `origin/main`.

Règles impératives :
- **STRICTEMENT EN LECTURE SEULE** : ne modifie AUCUN fichier, ne fais AUCUN commit, ne pousse rien, ne publie AUCUN commentaire ou revue sur GitHub, ne merge rien.
- Lis le diff complet `git diff origin/main...HEAD` et les fichiers modifiés autour du diff (contexte complet, pas seulement les lignes changées).

Points obligatoires à auditer :
1. **Correctness & Fail-closed** :
   - Vérifie en particulier la génération du fichier de commandes scellé et l'usage de `test-cmds ... 2>/dev/null || true` : en cas d'erreur de `isa-features.sh test-cmds` ou de fichier vide, la porte `verify-raw-tests.sh` bloque-t-elle bien de façon fail-closed (jamais PASS silencieux) ?
   - Vérifie `--repo` relatif vs absolu dans `opencode/isa-features.sh` et `_agent-run.yml` / `fr-sign-verify.yml` (plus de double préfixe `target/target/...`, plus d'empreinte vide `e3b0c442...`).
   - Vérifie le retrait de `**` avant le test `ISC-`, le support `.jsonl` et `<...>`.
   - Vérifie les validations de commandes dans `opencode/verify-raw-tests.sh` (injection shell, pipes, substitution `$(...)`, `;`, `&&`, contournements possibles).
   - Vérifie les timeouts / budgets configurables (`_agent-run.yml`, `fr-verify-parallel.yml`) et leurs valeurs par défaut rétrocompatibles.
2. **Règle 100 % générique** :
   - Vérifie qu'AUCUN nom de produit, chemin métier ou ISC métier n'est codé en dur dans les scripts ou workflows de production (les fixtures de tests anonymes sont OK).
3. **Sécurité & Qualité** :
   - Aucun secret, aucune fuite de clé (`ISA_STAMP_KEY`), aucune erreur avalée dangereusement, code propre et lisible.
4. **Tests** :
   - Vérifie que les tests ajoutés couvrent les cas nominaux ET les cas d'erreur / fail-closed.

Format de sortie final attendu (en français, concis, preuves exactes `fichier:ligne`) :
- **Verdict** : `APPROVE` ou `REQUEST_CHANGES` (en une ligne en tête)
- **Critique** (bloquants avant merge, avec `fichier:ligne` et correctif attendu ; ou « Aucun »)
- **Avertissements** (avec `fichier:ligne` ; ou « Aucun »)
- **Suggestions** (non bloquantes)
- **Points positifs**
