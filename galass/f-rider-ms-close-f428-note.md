# F (Rider MS) — fermer la note F4-28 + confirmer goldens (ISATool)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (pointe ≥ `f89c8e118`).
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.
Ligne visée (seule case ouverte) : `- [ ] **ISC-F4-28 — écart Papa à situer** : ...`.

## Décision Papa 30/11 22:30
« SOS présent dans les deux états (RIDE_ACTIVE et RIDE_RUNNING), rien à corriger. » Écart clos.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor f89c8e118 HEAD`.
2. `flutter test test/goldens` (sans `--update-goldens`, ne toucher aucun PNG). Recopier **la ligne de résumé exacte** de flutter et `flutter --version` (1re ligne). Un rouge → STOP, aucun tick.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. Fermer la note F4-28 : tick ISATool de la ligne si possible, sinon `replace` en ajoutant « — fermée 30/11 22:30 : décision Papa, SOS présent en RIDE_ACTIVE (rider_sos_sheet_golden_test) et RIDE_RUNNING (ISC-F4-28 cochée), rien à corriger » et passer la case à `[x]`. Ne rien supprimer.
5. `ISATool append --section "Decisions" --text "2026-11-30 22:30 — Papa : écart F4-28 clos, SOS présent dans les deux états ; goldens re-vérifiés <résumé flutter> au SHA <HEAD>."`
6. Contrôle : liste des ID identique avant/après ; une seule ligne `[ ]`→`[x]` ; 0 case `[ ]` restante.
7. Commit `chore(isa): F fermer note F4-28 + goldens re-vérifiés — rider MS`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, ligne exacte flutter test + version, verify OK, ligne avant/après, comptes.
