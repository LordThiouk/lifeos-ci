VERDICT: OK

# Revue finale lot C — partie B : workflows

- PR #89, branche `cursor/lot-c-verify-parallel-a030`, commit de la PR `cf536e7`
  (le HEAD local `4c89d12` n'ajoute que ce rapport).
- Base de comparaison : `origin/main`.
- Périmètre relu : `.github/workflows/fr-verify-parallel.yml`,
  `fr-fullrun.yml`, `fr-sign-verify.yml`, `fr-build-*.yml` (aditi-ui, anvil,
  engineer, forge-code) et `_agent-run.yml` (delta lié).
- Revue **lecture seule** ; aucune modification hors ce rapport, aucun push.

## Points obligatoires

1. **Output `status` de la grille** — présent : `fr-verify-parallel.yml:124-127`
   (output `workflow_call` sur `jobs.collect.outputs.status`), `:246`
   (output du job `collect`), `:361-366` (`status=ok` écrit dans `$GITHUB_OUTPUT`
   en fin de collecte). `fr-fullrun` le consomme via le job réutilisable
   `verify_parallel` (`fr-fullrun.yml:225-247`) et `gate` exige
   `status == ok` + `head_sha` non vide (`fr-fullrun.yml:377-398`) : une grille
   nominale ne boucle pas. (Cas BLOCK : voir M1.)
2. **Retry BLOCK mono-feature** — `retry_blocked` dispatche `fr-fullrun` avec
   `start_phase=build` et `feature="$feat"` (`fr-verify-parallel.yml:406-457`).
   L'entrée `feature` existe dans `fr-fullrun.yml:79-83`, est propagée aux
   4 briques build (`fr-fullrun.yml:152,173,194,215`), déclarée dans chaque
   `fr-build-*.yml` (dispatch + call) et transmise à `_agent-run.yml`
   (`_agent-run.yml:39`, validation `:238-239`, scoping ISA/prompt `:524-539`).
   Vera/Séréna ne sont jamais relancés par ce chemin.
3. **Concurrency `fr-sign-verify`** — le groupe inclut la feature :
   `fr-sign-verify.yml:78-82`, avec `cancel-in-progress: false`. Pas
   d'annulation mutuelle entre signatures de features différentes.
4. **Slug retry `job_name`** — `feat_slug` remplace `+` (`F1+F2` → `F1_F2`) :
   `fr-verify-parallel.yml:440-441` ; le plan slugifie aussi `job_suffix`
   (`opencode/verify-parallel-plan.sh:56-58,139-142`). Aucun `+` dans les noms.
5. **max-parallel / cache / commentaires** — borne 1..16 avec défaut 3
   (`fr-verify-parallel.yml:175-177`), appliquée à la stratégie (`:213`) ;
   `no_cache: true` + `reject_cache_hit: true` sur chaque cellule (`:233-234`) ;
   commentaires et récap postés uniquement sur la PR produit
   (`PRODUCT_REPO`, `:187-188`, `:327-340`).
6. **Matrice SHA figé + rôles** — SHA mémorisé une fois au plan (`:185`) et
   exposé (`:128-130`, `:202`) ; matrice limitée aux rôles `code-review`,
   `silas`, `forge-audit` (`opencode/verify-parallel-plan.sh:34`, `:157-158`).
   Aucun `-f model` ni input `model` dans la grille
   (`fr-verify-parallel.yml:456` le documente).

## Bloquants

Aucun.

## Mineurs

- **M1 — BLOCK + boucle générique.** Une cellule BLOCK échoue
  (`verify-status-gate.sh --require-verdict`, `_agent-run.yml:1364-1373`), donc
  le job réutilisable `verify_parallel` ressort en `failure` même si `collect`
  écrit `status=ok`. `gate` échoue (`fr-fullrun.yml:377-398`) et `loop`
  (`:400-414`) redispatch `only=verify-parallel` + `start_phase=build` en
  parallèle du build mono-feature de `retry_blocked` ; la grille relancée
  re-vérifie sans rebuild. Piste : ignorer `verify_parallel` dans `gate` quand
  `only=verify-parallel`, ou exposer BLOCK sans rendre la cellule rouge.
- **M2 — signatures parallèles.** `fr-verify-parallel.yml:381-404` lance une
  signature par feature PASS ; le groupe par feature (`fr-sign-verify.yml:81`)
  les exécute en parallèle sur la même branche, chacune commitant le même
  `fullrun-carry.json` et poussant en fast-forward sans rebase/retry
  (`fr-sign-verify.yml:168-175`). Avec ≥ 2 features PASS, les pushes entrent en
  concurrence : non-fast-forward pour toutes sauf une. Piste : sérialiser le
  push ou refetch/rebase + retry.
- **M3 — contexte du retry.** `retry_blocked` ne transmet ni `extra_repos`, ni
  `lifeos_write`, ni `model` (`fr-verify-parallel.yml:442-455`) : un rebuild
  mono-feature déclenché depuis une grille multi-repos perd ces entrées et ne
  peut pas carry vers les autres dépôts.
- **M4 — longueur `job_name`.** `"${IN_JOB}-retry-${feat_slug}"`
  (`fr-verify-parallel.yml:449`) ou `"{job_name}-{job_suffix}"` (`:230`) peut
  dépasser la borne de 64 caractères validée par `_agent-run.yml:230` et faire
  échouer le dispatch. Piste : tronquer le nom.
- **M5 — commentaires sur le chemin critique.** `collect` poste les cellules
  puis le récap sous `set -euo pipefail` (`fr-verify-parallel.yml:327-340`)
  avant d'écrire `status`/`blocked_features` (`:361-366`). Une erreur `gh`
  (rate limit, réseau, PR absente : `pr-review-comment.sh:124-125` refuse un
  `--pr` vide) empêche la production des outputs et fait échouer la porte.
  Piste : commentaires best-effort ou écriture des outputs avant.
- **M6 — SHA « figé » déclaratif.** Le SHA est mémorisé et exposé, mais chaque
  cellule clone la branche au moment du run (`_agent-run.yml:1645-1731`) et
  `collect` se contente d'avertir si HEAD a bougé
  (`fr-verify-parallel.yml:274-277`). Le PASS reste protégé par le hash ISC,
  mais la grille ne garantit pas strictement le même commit. Piste : checkout du
  `$HEAD_SHA` dans les cellules ou échec si HEAD a bougé.

## Tests exécutés

- `python3 yaml.safe_load` sur les 8 workflows du périmètre → OK.
- `bash opencode/tests/verify-parallel-plan-test.sh` → PASS.
- `bash opencode/tests/verify-workflow-test.sh` → PASS.
- `bash opencode/tests/verify-status-gate-test.sh` → 25 ok / 0 ko.
- `bash opencode/tests/reject-cache-hit-test.sh` → 34 ok / 0 ko.
- `bash opencode/tests/verify-verdict-test.sh` → 28 ok / 0 ko.
- `git diff --check origin/main...cf536e7` → propre ; aucun secret en dur dans
  le delta workflows.

## Conclusion

VERDICT: OK — les six points obligatoires sont implémentés et testés ; les
points M1–M6 sont des risques de robustesse (concurrence des signatures,
double boucle BLOCK, longueur de nom) à traiter en suivi, sans blocage.
