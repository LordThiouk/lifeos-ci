# Revue R2 — alignement voie Vera rewrite vs completeness_pre / build-sign (#104)

Lecture seule. Aucun commit/push/merge. Branche `cursor/vera-rewrite-carry-scope-fp-5924` @ `9e1aff8`.

## Check-list (≤10 min)

1. Comparer avec `opencode/sign-completeness-pre.mjs` (étape 1) : même schéma merge steps + `exportCarry` ; step 2 ici seulement.
2. Confirmer `sign_carry_step` (build / étape 4) **inchangé** ; `skip_sign_carry=true` court-circuite aussi le rewrite Vera.
3. Wiring : input `sign_vera_carry` → env `SIGN_VERA_CARRY` ; `fr-plan-vera` seul active ; Serena / build / task ne signent pas step 2 par défaut.
4. Adversarial conceptuel : Vera PASS + step2 déjà ancrée → **aucun** commit carry ; Vera PASS + step2 périmée → **un** commit `rewrite carry vera scope_fp` ; agent≠vera → no-op même si input true.
5. Aucun `-f model`. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves courtes.
Puis arrête-toi.
