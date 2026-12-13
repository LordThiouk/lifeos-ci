# Revue R2 — alignement close-prep/router vs gate #101 + wiring (PR #102)

Lecture seule. Aucun commit/push. Branche `cursor/close-prep-phase2-exclude-d865` @ `e2b9de2`.

## Check-list (≤10 min)

1. Comparer sémantique `scope_kind` close-prep/router avec `opencode/max-global-preflight-gate.sh` (#101) : même tirets, raison ≥3, kinds human/phase-2/deferred ; titres `###` + ligne.
2. Confirmer que `isa_all_checked` compte seulement claims `ISC|Bridge-*` (pas Remaining Work libre) et ignore phase2|deferred.
3. Exécuter les deux suites de tests ; vérifier cas phase-2/deferred OK + phase-2 sans raison REFUS + router close-prep malgré DROPPED ouverts.
4. Adversarial :
   - Bloc `### … [scope:phase-2 — …]` héritant sur cases ouvertes → **OK** (exclu)
   - `human` ouvert (ligne ou ###) → **REFUS**
   - Max global ≠ PASS → close-prep refuse même si ISA closeable
5. Aucun `-f model` / fr-close-max LLM dans les fichiers touchés. Si OK → CODE OK. Sinon BLOQUANT fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + preuves courtes.
Puis arrête-toi.
