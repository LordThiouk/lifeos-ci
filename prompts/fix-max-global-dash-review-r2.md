# Revue R2 rapide — dash refresh + hygiène

Lecture seule. Aucun commit/push. Branche `cursor/fix-max-global-dash-f30c`.

## Check-list (≤10 min)

1. `isa-pipeline-dash-refresh.sh` + `collect-status` dans `isa-pipeline.yml` : upsert unique (`isa-pipeline-dashboard:v1`), échecs/transitions, pas de `workflow_dispatch` / run Actions sur antenly (API commentaire seulement).
2. Exécuter `bash opencode/tests/isa-pipeline-dash-refresh-test.sh` et `isa-pipeline-dashboard-test.sh` (PASS).
3. Confirmer absence de `-f model` forcé dans les workflows touchés.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves courtes.
Puis arrête-toi.
