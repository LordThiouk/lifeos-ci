# Revue R1 — relay timeout_minutes → Max global (PR #105)

Lecture seule. Aucun commit/push/merge. Branche `cursor/isa-pipeline-global-timeout-55d4` @ `9498ad7`.

## Check-list (≤10 min)

1. Lire `.github/workflows/isa-pipeline.yml` job `max-global` / appel `fr-close-max` : confirmer `global_timeout_minutes: ${{ inputs.timeout_minutes }}` est passé.
2. Confirmer que sans ce relay, Max global gardait le défaut fr-max (10) alors que `timeout_minutes` du dispatch ne s'appliquait qu'aux Max feature.
3. Vérifier qu'aucun autre champ n'est modifié (pas de `model`, pas d'affaiblissement de porte, pas de changement de routing).
4. Diff minimal : +3 lignes (commentaire + `global_timeout_minutes`). Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + 3–8 lignes de preuves.
Puis arrête-toi.
