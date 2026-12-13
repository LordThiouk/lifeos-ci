Revue de code R2 (indépendante de R1) de la PR #107 (diff `git diff origin/main...HEAD`) sur la branche courante. Lecture seule : aucun commit, aucun push, aucun merge.

Objectif : un PASS Serena DOIT réécrire et signer l'étape 3 de fullrun-carry.json avec scope_fp courant + sha courant. Plan-only 1–3. JAMAIS 4–7. Ne PAS affaiblir proveStart ni buildSignGuardError. 0 paramètre model.

Vérifie :
- `--step` hors {2,3} → exit 64.
- Wiring serena : `sign_vera_carry: true` + mapping `plan_step=3` + `--step "$plan_step"`.
- Commit carry `[skip ci]` seulement si dirty.
- Tests shell `sign-vera-carry-test.sh` couvrent le cas Serena (step2 current + step3 stale).
- Aucune fuite de clé / pas de régression Vera étape 2.

Rends UNIQUEMENT :
VERDICT: CODE OK
ou
VERDICT: CHANGEMENTS DEMANDÉS
suivi de 5–10 puces factuelles. Aucun autre texte.