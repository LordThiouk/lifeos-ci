# Étape A2 — Backend MS : ISC-61.1–61.7 hors lot + Bridge-F5-2 (≤10 replace)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.

## Règles

- ISATool `bun` ; clé runner ; **`replace` seulement** ; **aucun tick** ; **≤ 10 replace**.
- IDs / cases / `progress:` inchangés. Ambiguë → lister. Pas main/merge/force/reset/revert. Pas de secret.
- Timeout/quota → STOP, pas de relance.
- `verify` d’abord ; si `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.

## Remplacements

1–7. **ISC-61.1 … ISC-61.7** (Features + éventuellement Test Strategy si budget) : ajouter clairement **« hors lot, décision Papa 30/11 »** dans le texte de preuve/statut (ne pas cocher/décocher).
8. **Bridge-F5-2** : marquer **« hors lot (V2), décision Papa 30/11 »**.

Ne pas toucher Bridge-F4/F17/F18, FAILED/DEFERRED, non-ISC, Decisions, ISC-22 rollback.

## Après

Commit `chore(isa): étape A2 hors lot 61.x + F5-2 — backend MS`.  
`/tmp/task_done.md` : SHA, verify OK, progress, ID, replace OK/KO, ambiguës.
