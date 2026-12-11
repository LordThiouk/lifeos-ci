# Revue CODE opencode — lot D Max parallèle (lifeos-ci PR #90)

Branche `cursor/lot-d-max-parallel-9b4b`. **Revue de code**, pas du plan.

## Périmètre à lire EN ENTIER (ligne à ligne)

1. `.github/workflows/fr-max-parallel.yml`
2. `.github/workflows/fr-close-max.yml` (read_only_target / no_cache / reject_cache_hit)
3. `.github/workflows/fr-fullrun.yml` (job `only=max-parallel`, retry build)
4. `.github/workflows/_agent-run.yml` (branches `max/<isa>/<feature>` ; préflight `ISA_STAMP_KEY` pour exemption human-tick)
5. `opencode/max-parallel-plan.sh`
6. `opencode/pr-review-comment.sh` (`--kind max`)
7. `opencode/tests/max-parallel-plan-test.sh` + entrée dans `opencode/tests/run-all.sh`

## Consigne

1re ligne de `/tmp/task_done.md` : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis verdict **CODE OK** / **À CORRIGER** / **BLOQUANT** avec points numérotés citant `fichier:ligne`.

## Critères

1. 1 Max/feature // read-only, branches `max/<isa>/<feature>`, max-parallel réglable défaut 3.
2. Porte cache : no_cache + reject_cache_hit (model=cache/vide/inconnu = BLOCK).
3. Max global seulement si tous Max feature PASS ; sinon SKIP.
4. Commentaires complets + récap uniquement PR produit.
5. BLOCK feature → retry build mono-feature ; autres gardent PASS si ISC inchangés.
6. Aucun param model forcé. Pas de secrets loggés.
7. Préflight : `ISA_STAMP_KEY` dans l'env du process bun (humanKeyFromEnv) pour ne pas compter une claim human cochée comme « sans [@sha] ».
8. Tests shell + shellcheck/actionlint attendus verts.

Interdit : merge, push main, inventer des secrets, modifier le code (revue seule).
