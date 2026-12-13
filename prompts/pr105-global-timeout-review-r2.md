# Revue R2 — alignement relay timeout Max global vs Max feature (#105)

Lecture seule. Aucun commit/push/merge. Branche `cursor/isa-pipeline-global-timeout-55d4` @ `9498ad7`.

## Check-list (≤10 min)

1. Comparer le passage de `timeout_minutes` aux Max feature vs `global_timeout_minutes` vers Max global : même source `${{ inputs.timeout_minutes }}`.
2. Confirmer que `fr-close-max` / `_agent-run` consomme bien `global_timeout_minutes` pour budgéter Max global (pas seulement un champ cosmétique).
3. Adversarial : dispatch `timeout_minutes=28` + `next_step=max-global` → budget Max global ≥28 (pas 10) ; `timeout_minutes` vide/défaut → comportement inchangé côté défaut.
4. Aucun `-f model`. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves courtes.
Puis arrête-toi.
