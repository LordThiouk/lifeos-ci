# Revue R1 — isa_all_checked IDs claim seuls / Remaining Work (PR #103)

Lecture seule. Aucun commit/push/merge. Branche `cursor/close-prep-claim-id-only-d865` @ `08c1c49`.

## Check-list (≤10 min)

1. Lire le diff `isa_all_checked` dans `opencode/isa-pipeline-close-prep.sh` et `opencode/isa-pipeline-router.sh` : match `^- [ ] (**)?(ISC|Bridge)-…` immédiatement après la case.
2. Exécuter `bash opencode/tests/isa-pipeline-close-prep-test.sh` (PASS, cas Remaining Work inclus).
3. Adversarial tmp ISA :
   - `- [ ] Relire … (ISC-8, ISC-36)` Remaining Work → **OK** (ignoré)
   - `- [ ] Gel du corpus…` → **OK**
   - `- [ ] ISC-X: ouvert` sans scope → **REFUS** (`refuse:isc_open`)
   - `- [ ] **ISC-1**: …` bold juste après case → **compté** (claim)
   - `- [ ] ISC-6: [DROPPED] [scope:phase-2 — raison≥3]` → **OK** (exclu phase-2)
   - `[scope:human — …]` ouvert → **REFUS**
4. Fail-closed : prose citant ISC ne doit plus bloquer ; vraie claim ouverte hors phase-2/deferred/human reste REFUS. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + 3–8 lignes de preuves.
Puis arrête-toi.
