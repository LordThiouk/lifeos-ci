# Revue R2 — IDs LifeOS + Remaining Work + deferred (PR #101)

Lecture seule. Aucun commit/push. Branche `cursor/max-global-phase2-dropped-bc53` @ `ffcefb5`.

## Check-list (≤10 min)

1. Confirmer `is_claim_id` : seuls `ISC*` / `ANTI*` / `A[0-9]…` — Remaining Work (`Gel`, `Phase`, `Relire`, …) ignorés.
2. Exécuter `bash opencode/tests/max-global-preflight-gate-test.sh` (PASS) ; vérifier cas Remaining Work + deferred + phase-2 sans raison.
3. Adversarial tmp ISA :
   - Remaining Work `- [ ] Gel …` / `- [ ] Phase …` seuls → **OK** (ignorés)
   - `[scope:deferred — reporté à FR-09]` ouvert → **OK**
   - `[scope:phase-2]` sans tiret/raison → **REFUS**
   - Open claim auto `ISC-*` hors scope → **REFUS** (fail-closed inchangé)
4. Wiring `_agent-run.yml` : gate toujours si `IN_FEATURE` vide + `PREFLIGHT_FEATURE` (Max global).
5. Aucun `-f model` forcé dans les fichiers touchés. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves courtes.
Puis arrête-toi.
