# Revue R1 — porte Max global phase-2 DROPPED fail-closed (PR #101)

Lecture seule. Aucun commit/push. Branche `cursor/max-global-phase2-dropped-bc53` @ `ffcefb5`.

## Check-list (≤10 min)

1. Lire `opencode/max-global-preflight-gate.sh` : `scope_kind` + `is_claim_id` ; exclusions `phase2|deferred` ; human toujours bloquant.
2. Exécuter `bash opencode/tests/max-global-preflight-gate-test.sh` (doit PASS).
3. Adversarial manuel rapide (tmp ISA) :
   - `- [ ] ISC-6: [DROPPED — …] [scope:phase-2 — décision Papa 2026-11-11]` + couverture complète → **OK** (rc=0)
   - `- [ ] ISC-X: ouvert` sans scope → **REFUS**
   - `- [ ] **ANTI-1**` bold ouvert → **REFUS**
   - `[scope:human — …]` ouvert → **REFUS**
   - `preflight_feature` omettant une feature atomique → **REFUS**
   - `[scope:phase-2]` **sans raison** (≥3) → **REFUS** (marqueur inopérant)
4. Fail-closed : seuls les ouverts avec `[scope:phase-2|deferred — raison]` (ou human) sont exclus ; tout autre ouvert refuse Max global.
5. Si tests PASS + adversarial OK → CODE OK. Sinon BLOQUANT avec fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + 3–8 lignes de preuves.
Puis arrête-toi.
