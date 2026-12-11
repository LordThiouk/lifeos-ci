VERDICT: OK

# Revue finale lot C — partie B : workflows

- PR #89, branche `cursor/lot-c-verify-parallel-a030`, HEAD `cf536e7`.
- Base de comparaison : `origin/main`.
- Périmètre : `.github/workflows/fr-verify-parallel.yml`, `fr-fullrun.yml`,
  `fr-sign-verify.yml`, `fr-build-*.yml` (aditi-ui, anvil, engineer, forge-code)
  et `_agent-run.yml` (delta lié).
- Revue **lecture seule** ; aucune modification hors ce rapport.

## Vérifications des points obligatoires

1. **Output `status` de la grille** — présent et branché :
   `fr-verify-parallel.yml:125-127` (output `workflow_call`),
   `fr-verify-parallel.yml:246` (output du job `collect`),
   `fr-verify-parallel.yml:362` (`status=ok` écrit dans `$GITHUB_OUTPUT`).
   `fr-fullrun.yml` consomme `verify_parallel` dans `gate` (`:369`) et `loop` (`:411`).
   Pour une grille sans verdict BLOCK, `status=ok` + `head_sha` non vide satisfont
   `gate`, donc `loop` ne se déclenche pas. (Cas BLOCK : voir M1.)
2. **Retry BLOCK mono-feature** — `retry_blocked` dispatche bien
   `fr-fullrun.yml` avec `start_phase=build` et `feature="$feat"`
   (`fr-verify-parallel.yml:406-456`). L'entrée `feature` existe dans
   `fr-fullrun.yml:79-83`, est propagée aux 4 briques build (`:152`, `:173`,
   `:194`, `:215`), puis à `_agent-run.yml` (`:39`, scoping prompt/ISA `:524-539`).
   Vera/Séréna (plan) ne sont jamais relancés par ce chemin.
3. **Concurrency `fr-sign-verify`** — le groupe inclut la feature :
   `fr-sign-verify.yml:78-82` (`...-sign-${{ inputs.feature }}`), avec
   `cancel-in-progress: false`.
4. **Slug `job_name` sans `+`** — `feat_slug` remplace `+` par `_`
   (`fr-verify-parallel.yml:440-449`) ; le plan produit aussi un `job_suffix`
   slugifié (`opencode/verify-parallel-plan.sh:139-142`, testé).
5. **max-parallel / cache / commentaires** — borne 1..16
   (`fr-verify-parallel.yml:175-177`) ; `max-parallel` appliqué à la stratégie
   (`:213`) ; `no_cache: true` + `reject_cache_hit: true` (`:233-234`) ;
   commentaires et récap uniquement sur la PR produit (`PRODUCT_REPO`,
   `:187-188`, `:327-341`).
6. **SHA figé + rôles** — SHA calculé une fois au plan (`:185`, `:198`, `:202`)
   et exposé en output (`:129-131`) ; matrice limitée aux rôles
   `code-review`, `silas`, `forge-audit`
   (`opencode/verify-parallel-plan.sh:34`, `:157-158`). Aucun `-f model`
   ni input `model` dans la grille.

## Problèmes bloquants

Aucun.

## Problèmes non bloquants

- **M1 — BLOCK + boucle générique.** `status=ok` corrige bien le cas nominal,
  mais un verdict BLOCK fait échouer la cellule `_agent-run`
  (`verify-status-gate.sh --require-verdict`, `_agent-run.yml:1364-1373`).
  Le job réutilisable `verify_parallel` ressort alors en `failure` ; `gate`
  échoue (`fr-fullrun.yml:382-398`) et `loop` relance la grille
  (`fr-fullrun.yml:414`) **en plus** du dispatch ciblé de `retry_blocked`.
  Piste : exclure `verify_parallel` du calcul de `loop` quand
  `only=verify-parallel`, ou considérer une grille « collectée » comme succès
  pour la porte.
- **M2 — signatures parallèles.** Le groupe de concurrence par feature
  (`fr-sign-verify.yml:81`) autorise plusieurs signatures simultanées sur la
  **même branche cible**. Chacune clone, commit puis `push origin HEAD:...`
  (`fr-sign-verify.yml:171-183`) sans rebase/retry : un push peut échouer en
  non-fast-forward. Piste : sérialiser les pushes ou refetch/rebase + retry.
- **M3 — contexte du retry.** `retry_blocked` ne transmet ni `extra_repos`, ni
  `lifeos_write`, ni `model` (`fr-verify-parallel.yml:426-456`) : un build
  mono-feature déclenché depuis une grille multi-repos perd ces entrées.
- **M4 — longueur `job_name`.** `"${IN_JOB}-retry-${feat_slug}"`
  (`fr-verify-parallel.yml:449`) peut dépasser la borne de 64 caractères de
  `_agent-run.yml:230`, ce qui ferait échouer la validation du retry.
- **M5 — commentaires sur le chemin critique.** `collect` poste cellules puis
  récap sous `set -euo pipefail` avant d'écrire `status`/`blocked_features`
  (`fr-verify-parallel.yml:327-362`). Une erreur `gh` (rate limit, réseau)
  empêche la production des outputs et fait échouer la porte. Piste :
  rendre les commentaires best-effort (`|| true` ciblé).
- **M6 — SHA « figé » déclaratif.** Le SHA est mémorisé et exposé, mais chaque
  cellule clone la branche au moment du run ; `collect` se contente d'avertir
  si HEAD a bougé (`fr-verify-parallel.yml:256-259`). Le PASS reste protégé par
  le hash ISC, mais la grille ne vérifie pas strictement le même commit.

## Tests exécutés

- `python3 yaml.safe_load` sur les 8 workflows du périmètre → OK.
- `bash opencode/tests/verify-parallel-plan-test.sh` → PASS.
- `bash opencode/tests/verify-workflow-test.sh` → PASS.
- `bash opencode/tests/verify-status-gate-test.sh` → 25 ok / 0 ko.
- `bash opencode/tests/reject-cache-hit-test.sh` → 34 ok / 0 ko.
- `git diff --check origin/main...HEAD` → propre.
- Aucun secret en dur détecté dans le delta workflows.

## Conclusion

VERDICT: OK — les six points obligatoires sont implémentés ; les points M1–M6
sont des risques de robustesse à traiter en suivi, sans blocage de la revue.
