# Revue R2 — alignement claim-id close-prep vs max-global (#103)

Lecture seule. Aucun commit/push/merge. Branche `cursor/close-prep-claim-id-only-d865` @ `08c1c49`.

## Check-list (≤10 min)

1. Comparer avec `opencode/max-global-preflight-gate.sh` (`is_claim_id` / scan case) : IDs LifeOS en tête de claim seulement ; Remaining Work (`Gel`, `Relire`, `Phase`, …) ignorés.
2. Confirmer close-prep **et** router ont le même regex post-case ; phase-2/deferred (raison≥3) toujours exclus ; human toujours bloquant.
3. Exécuter close-prep-test + router-test ; vérifier qu’une vraie `ISC-*` / `Bridge-*` ouverte hors exclusion refuse toujours.
4. Adversarial :
   - `- [ ] Voir aussi ISC-10 demain` (prose) → **OK**
   - `- [ ] Bridge-1: …` ouvert → **REFUS**
   - `- [ ] *ISC-2*: …` (italique seul, pas `**`) → **REFUS ou ignoré** ? documenter ; fail-closed préféré si ambigu.
5. Aucun `-f model`. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves courtes.
Puis arrête-toi.
