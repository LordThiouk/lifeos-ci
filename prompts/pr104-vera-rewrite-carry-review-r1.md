# Revue R1 — Vera rewrite carry scope_fp (PR #104)

Lecture seule. Aucun commit/push/merge. Branche `cursor/vera-rewrite-carry-scope-fp-5924` @ `9e1aff8`.

## Check-list (≤10 min)

1. Lire `opencode/sign-vera-carry.mjs` : réécrit **seulement** step 2 si absente ou `scope_fp`/`fp` ≠ empreinte courante ; conserve les autres steps ; `exportCarry` + JSON `{ok,wrote,step}`.
2. Lire `_agent-run.yml` `sign_vera_carry_step` : gated par `SIGN_VERA_CARRY=true` + `IN_AGENT=vera` + `OC_STATUS=ok` + `ISA_STAMP_KEY` ; script via `TOOLS_DIR` ; commit `[skip ci]` si dirty.
3. Confirmer `fr-plan-vera.yml` passe `sign_vera_carry: true` ; défaut `_agent-run` = `false` (autres briques inchangées).
4. Exécuter `bash opencode/tests/sign-vera-carry-test.sh` (PASS).
5. Fail-closed : sans clé → erreur run ; déjà ancré → no-op ; **pas** de signature step 4 ici. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + 3–8 lignes de preuves.
Puis arrête-toi.
