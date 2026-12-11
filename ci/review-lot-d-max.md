# Revue opencode — lot D Max parallèle (lifeos-ci PR)

Branche `cursor/lot-d-max-parallel-9b4b`. Cible : fichiers lot D uniquement
(`fr-max-parallel.yml`, `max-parallel-plan.sh`, `pr-review-comment.sh` kind max,
`fr-close-max` read_only, `fr-fullrun` only=max-parallel, `_agent-run` branches max/).

## Consigne
Revue CI stricte. 1re ligne de `/tmp/task_done.md` : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis verdict **PLAN OK** / **À CORRIGER** / **BLOQUANT** avec points numérotés.

## Critères
1. 1 Max/feature // read-only, branches `max/<isa>/<feature>`, max-parallel réglable défaut 3.
2. Porte cache : no_cache + reject_cache_hit (model=cache/vide/inconnu = BLOCK).
3. Max global seulement si tous Max feature PASS ; sinon SKIP.
4. Commentaires complets + récap uniquement PR produit (pas extra_repos).
5. BLOCK feature → retry build mono-feature ; autres gardent PASS si ISC inchangés.
6. Aucun param model forcé dans le workflow Max parallel. Pas de secrets loggés.
7. Tests shell + shellcheck/actionlint verts.

Interdit : merge, push main, inventer des secrets.
