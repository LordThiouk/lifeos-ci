# Revue R2 — alignement drop 4–7 vs chaîne FullRun (#106)

Lecture seule. Aucun commit/push/merge. Branche `cursor/vera-carry-plan-steps-only-a4d2` @ HEAD.

## Check-list (≤10 min)

1. Confirmer que drop 4–7 au rewrite Vera est **voulu** : après ré-ancrage scope_fp, build/verify/max doivent être re-prouvés (pas affaiblissement de porte).
2. Adversarial : carry avec step4 pass + scope_fp step2 périmé → rewrite OK (écrit step2, sans step4) ; step2 déjà ancré → no-op.
3. Completeness_pre / sign_carry_step build **inchangés**. Aucun `-f model`. Si OK → CODE OK.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves.
Puis arrête-toi.
