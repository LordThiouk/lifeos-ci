# Revue R1 — close-prep/router phase-2 DROPPED fail-closed (PR #102)

Lecture seule. Aucun commit/push. Branche `cursor/close-prep-phase2-exclude-d865` @ `e2b9de2`.

## Check-list (≤10 min)

1. Lire `opencode/isa-pipeline-close-prep.sh` : `isa_all_checked` avec `scope_kind` ; exclusions `phase2|deferred` (raison ≥3) ; human / ISC auto ouverts restent bloquants.
2. Lire `opencode/isa-pipeline-router.sh` : même `isa_all_checked` ; décision `close-prep` si ISA closeable + Max global PASS.
3. Exécuter :
   - `bash opencode/tests/isa-pipeline-close-prep-test.sh` (PASS)
   - `bash opencode/tests/isa-pipeline-router-test.sh` (ALL ROUTER TRANSITIONS OK)
4. Adversarial manuel rapide (tmp ISA via `check` ou logique awk) :
   - `- [ ] ISC-6: [DROPPED — …] [scope:phase-2 — décision Papa 2026-11-11]` + reste coché → **OK** (exclu)
   - `- [ ] ISC-99: … [scope:deferred — acte Papa hors build]` → **OK**
   - `- [ ] ISC-X: ouvert` sans scope → **REFUS** (`refuse:isc_open`)
   - `[scope:human — …]` ouvert → **REFUS**
   - `[scope:phase-2]` **sans raison** (≥3) → **REFUS** (marqueur inopérant)
5. Fail-closed : seuls `[scope:phase-2|deferred — raison≥3]` ouverts sont exclus ; tout autre ouvert refuse close-prep. Si tests PASS + adversarial OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + 3–8 lignes de preuves.
Puis arrête-toi.
