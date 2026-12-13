# Revue R1 — Vera rewrite carry plan-only 1–3 (PR #106)

Lecture seule. Aucun commit/push/merge. Branche `cursor/vera-carry-plan-steps-only-a4d2` @ HEAD.

## Check-list (≤10 min)

1. Lire `opencode/sign-vera-carry.mjs` : à la rewrite step 2, seules les clés `1|2|3` sont fusionnées (`PLAN_IDS`) ; 4–7 droppées.
2. Motif : `FullRunCarry.exportCarry` refuse si `out["4"] && buildSignGuardError` — cas tip antenly#53 (step4 pass + preuves périmées).
3. Exécuter `bash opencode/tests/sign-vera-carry-test.sh` (inclut cas mock garde build).
4. Porte Vera / `SIGN_VERA_CARRY` / fr-plan-vera **inchangés**. Aucun `-f model`. Si OK → CODE OK.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves.
Puis arrête-toi.
