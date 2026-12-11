# Re-revue CODE — lot D Max (commit 9e0ffea, PR #90)

Branche `cursor/lot-d-max-parallel-9b4b` @ `9e0ffea`. **Re-revue ciblée** des correctifs après verdict BLOQUANT (commentaire sur c17c2c6).

## Correctifs à vérifier (commits `bc868f2` + `9e0ffea`)

1. Anti PASS périmé : `collect` / `max_global` conditionnés à `needs.max_feature.result == 'success'` (et `MAX_FEATURE_RESULT` force `all_pass=false`).
2. `all-pass` fail-closed : plus de `|| true` ; `resolve_features` capturé hors process-sub ; feature/ISA invalide → rc≠0 (jamais `yes`).
3. `run_global=false` → récap `SKIP` (pas PENDING) ; commentaire global_gate si désactivé.
4. Motif BLOCK : `|` sanitizé dans `load_cell` (jq `gsub`).
5. Tests : fail-open `all-pass BAD` ; portes `MAX_FEATURE_RESULT` / `needs.max_feature.result` / `RUN_GLOBAL` ; SC2016 actionlint corrigé.

## Périmètre

Lire en entier : `fr-max-parallel.yml`, `max-parallel-plan.sh`, `opencode/tests/max-parallel-plan-test.sh`. Relire rapidement `_agent-run.yml` (reject_cache_hit invalidate) et `fr-close-max.yml` / `fr-fullrun.yml` si besoin.

## Consigne

1re ligne de `/tmp/task_done.md` : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis verdict **CODE OK** / **À CORRIGER** / **BLOQUANT** avec points `fichier:ligne`.
Exécuter si possible : `bash opencode/tests/max-parallel-plan-test.sh`.

Interdit : merge, push main, param model, inventer secrets, modifier le code (revue seule).
