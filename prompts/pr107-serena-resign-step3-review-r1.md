Revue de code R1 de la PR #107 (diff `git diff origin/main...HEAD`) sur la branche courante. Lecture seule : aucun commit, aucun push, aucun merge.

Contexte : un PASS Serena (antenly#53) laissait fullrun-carry.json étape 3 avec un scope_fp périmé → préflight build code 2 (porte=serena). Vera réécrivait déjà l'étape 2 via sign_vera_carry.

Vérifie STRICTEMENT :
1. `opencode/sign-vera-carry.mjs` accepte `--step 2|3` (défaut 2) et réécrit UNIQUEMENT cette étape si absente/scope_fp périmé, avec scope_fp courant + sha courant.
2. Fusion PLAN_IDS 1–3 seulement ; JAMAIS ré-asserter 4–7 (buildSignGuardError).
3. `_agent-run.yml` : SIGN_VERA_CARRY + agent vera→2 / serena→3, OC_STATUS=ok, 0 modèle, ISA_STAMP_KEY fail-closed.
4. `fr-plan-serena.yml` passe `sign_vera_carry: true`. Vera inchangé étape 2.
5. `proveStart` / `buildSignGuardError` non affaiblis.
6. Tests : step 2 à jour + step 3 vieux scope_fp → rewrite 3 ; 4–7 ignorées.

Rends UNIQUEMENT :
VERDICT: CODE OK
ou
VERDICT: CHANGEMENTS DEMANDÉS
suivi de 5–10 puces factuelles (fichiers:lignes). Aucun autre texte.