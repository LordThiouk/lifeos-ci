VERDICT: OK

# Revue finale lot C — partie B : workflows (lecture seule)

- PR #89, branche `cursor/lot-c-verify-parallel-a030`, commit de la PR `cf536e7`
  (le HEAD local n'ajoute que ce rapport).
- Base de comparaison : `origin/main`.
- Périmètre relu : `.github/workflows/fr-verify-parallel.yml`,
  `fr-fullrun.yml` (delta verify-parallel / feature / gate / loop),
  `fr-sign-verify.yml`, `fr-build-*.yml` (aditi-ui, anvil, engineer, forge-code)
  et `_agent-run.yml` (delta lié : `--model` au cache verdict).
- Aucune modification hors rapport, aucun push, aucun secret affiché, pas de `sudo`.

## Points obligatoires

1. **Output `status` de `fr-verify-parallel`** — présent et branché :
   output `workflow_call` `status` (`fr-verify-parallel.yml:124-127`) alimenté par
   `jobs.collect.outputs.status` (`:245`), `status=ok` écrit en fin de collecte
   (`:361-366`). `fr-fullrun` appelle la grille en job réutilisable
   (`fr-fullrun.yml:225-246`) et `gate` exige, pour tout job sauf `max`,
   `result ∈ {success, skipped}` **et** `outputs.status == ok` +
   `outputs.head_sha != ''` (`fr-fullrun.yml:377-398`) ; `head_sha` est exposé
   par la grille (`fr-verify-parallel.yml:128-130`, figé `:185`, `:202`).
   Chemin nominal `only=verify-parallel` : plan + cells vertes → `status=ok` →
   `gate` vert, `code_review`/`forge_audit`/`silas`/`max` exclus par
   `inputs.only != 'verify-parallel'` / `only=='max'` (   `:256`, `:282`, `:309`,
   `:338`) → pas de boucle. (Cas BLOCK : M1.)
2. **Retry BLOCK mono-feature** — `retry_blocked` (`fr-verify-parallel.yml:406-457`)
   redispatche `fr-fullrun` avec `start_phase=build` (`:452`) et `feature="$feat"`
   (`:453`), sans `model` (`:456`). `feature` est déclarée dans `fr-fullrun`
   (`fr-fullrun.yml:79-83`), propagée aux 4 briques build (`:152`, `:173`,
   `:194`, `:215`) et aux 3 briques verify (`:265`, `:291`, `:318`), puis à
   `_agent-run.yml` (entrée `:39`, validation `:238-241`, extraction/prompt
   scopé `:526-539`, hash ISC `:775`, `:835`). `start_phase=build` exclut
   `vera`/`serena` (`fr-fullrun.yml:104`, `:123`) : pas de rebuild d'ISA entière
   hors scope.
3. **Concurrency `fr-sign-verify`** — groupe incluant la feature :
   `agent-<repo>-<branch>-sign-<feature>` avec `cancel-in-progress: false`
   (`fr-sign-verify.yml:78-82`). Les signatures de features différentes ne
   s'annulent plus mutuellement (les inputs `feature` existent bien en
   `workflow_dispatch` et `workflow_call`, `:41-46` et `:63-68`).
4. **Slug retry `job_name`** — `feat_slug` remplace `+` et purifie
   (`F1+F2` → `F1_F2`) avant `-f job_name` (`fr-verify-parallel.yml:440-441`,
   `:449`) ; la matrice slugifie aussi `job_suffix`
   (`opencode/verify-parallel-plan.sh:55-58`, `:139`), donc aucun `+` n'atteint
   la regex `^[A-Za-z0-9._-]{1,64}$` de `_agent-run.yml:230`.
5. **max-parallel / cache / commentaires** — `max_parallel` borné 1..16 avec
   défaut 3 (`fr-verify-parallel.yml:175-177`), appliqué à la stratégie
   (`:213`, `fromJSON`) ; `no_cache: true` + `reject_cache_hit: true` sur
   chaque cellule (`:233-234`) ; commentaires et récap postés uniquement sur la
   PR du dépôt produit (`PRODUCT_REPO`, `:187-188`, `:327-340`), jamais sur
   lifeos-ci.
6. **Matrice SHA figé + rôles** — SHA mémorisé une seule fois au plan
   (`:185`), exposé (`:128-130`, `:202`) et comparé au HEAD courant en
   collecte (`:274-277`) ; rôles limités à `code-review`, `silas`, `forge-audit`
   (`opencode/verify-parallel-plan.sh:34`, `:139`) ; aucun `-f model` ni input
   `model` dans la grille (`fr-verify-parallel.yml` : seul `--model` affiche le
   modèle lu dans le cache de verdict, `:320-330` ; intention documentée
   `:456`).

## Bloquants

Aucun.

## Mineurs

- **M1 — BLOCK → `gate` rouge → boucle bornée.** Une cellule BLOCK fait échouer
  le job `verify` (`_agent-run.yml:1364-1373`, `verify-status-gate.sh
  --require-verdict`), donc le job réutilisable `verify_parallel` ressort en
  `failure` même quand `collect` écrit `status=ok`. `gate` échoue alors sur
  `result != success` (`fr-fullrun.yml:383-386`) et `loop` (`:400-414`)
  redispatche `only=verify-parallel` + `start_phase=build` en parallèle du
  build mono-feature de `retry_blocked` : la grille relancée re-vérifie sans
  rebuild (même BLOCK) jusqu'à `max_attempts`. Piste : neutraliser
  `verify_parallel` dans `gate` quand `only=verify-parallel`, ou exposer un
  verdict BLOCK sans rendre la cellule rouge.
- **M2 — courses d'écriture entre signatures parallèles.** La matrice `sign`
  (`fr-verify-parallel.yml:381-404`) lance une signature par feature PASS ;
  avec le groupe par feature (`fr-sign-verify.yml:81`) elles tournent en
  **parallèle** sur la même branche, chacune cloneant au démarrage
  (`:119`) et poussant en fast-forward sans refetch/rebase ni retry
  (`:168-175`). Avec ≥ 2 features PASS, le second push est rejeté
  (non-fast-forward) → job `sign` rouge → `verify_parallel` rouge → `gate`/`loop`
  (auto-réparé à la tentative suivante, mais coût d'une grille entière).
  Piste : sérialiser les pushes (groupe commun + `cancel-in-progress: false`
  avec un seul pending, ou verreille distante), ou `fetch --rebase` + retry.
- **M3 — contexte partiel du retry.** `retry_blocked` ne transmet ni
  `extra_repos`, ni `lifeos_write`, ni `model` (`fr-verify-parallel.yml:442-455`)
  : un rebuild mono-feature déclenché depuis une grille multi-repos perd ces
  entrées et ne peut pas carry vers les autres dépôts.
- **M4 — longueur de `job_name`.** `"${IN_JOB}-retry-${feat_slug}"`
  (`fr-verify-parallel.yml:449`) ou `"{job_name}-{job_suffix}"` (`:230`) peut
  dépasser les 64 caractères validés par `_agent-run.yml:230` et faire échouer
  toutes les cellules/retries du lot. Piste : tronquer à 64 (ou valider
  `job_name` au plan).
- **M5 — commentaires sur le chemin critique.** `collect` poste les cellules
  puis le récap (`fr-verify-parallel.yml:327-340`) **avant** d'écrire
  `status`/`blocked_features` (`:361-366`) sous `set -euo pipefail` : une erreur
  `gh` (rate limit, réseau) empêche les outputs → `collect` rouge → `gate`
  échoue alors que les verdicts existent. (L'absence de PR est déjà refusée au
  plan par `find-pr`, `pr-review-comment.sh:56`.) Piste : écrire les outputs
  d'abord ou commenter en best-effort.
- **M6 — SHA « figé » déclaratif.** Le SHA est mémorisé/exposé mais chaque
  cellule clone la branche au moment du run (`_agent-run.yml:1645-1731`) et
  `collect` se contente d'avertir si HEAD a bougé (`fr-verify-parallel.yml:274-277`).
  Le PASS reste protégé par le hash ISC, mais la grille ne garantit pas
  strictement le même commit. Piste : checkout du `$HEAD_SHA` dans les cellules
  ou échec si HEAD a bougé.

## Tests exécutés

- `python3 yaml.safe_load` sur les 8 workflows du périmètre → OK.
- `bash opencode/tests/verify-parallel-plan-test.sh` → PASS.
- `bash opencode/tests/verify-workflow-test.sh` → PASS.
- `bash opencode/tests/verify-status-gate-test.sh` → 25 ok / 0 ko.
- `bash opencode/tests/reject-cache-hit-test.sh` → 34 ok / 0 ko.
- `bash opencode/tests/verify-verdict-test.sh` → 28 ok / 0 ko.
- `git diff --check origin/main...HEAD` → propre ; aucun secret en dur, aucun
  `sudo` ajouté dans le delta workflows.

## Conclusion

VERDICT: OK — les six points obligatoires sont implémentés et testés. M1–M6 sont
des risques de robustesse (concurrence des signatures, double boucle BLOCK,
longueur de nom, commentaires bloquants) à traiter en suivi, sans blocage de la
PR #89.
