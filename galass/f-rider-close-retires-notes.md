# F (Rider) — fermer les lignes retirées (lot) et les notes de suivi (MS) (ISATool)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (tip ≥ `3473054e0`).
ISA 1 : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.
ISA 2 : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

## Partie 1 — Rider lot : ISC-22 et ISC-22.1 (retirées, décision Papa 30/11 : ISC-22 = Driver seulement)
Les deux lignes commencent par `retiré, décision Papa 30/11`. Les fermer : `ISATool tick` chacune, evidence = « retiré du Rider, décision Papa 30/11 (ISC-22 = Driver seulement) ; traité côté Driver commit 2e2c8dd » + `[@sha HEAD]`. **Ne pas toucher Bridge-1** (reste ouvert).

## Partie 2 — Rider MS : notes de suivi `- [ ]` sans ID (≈8 lignes, sous Remaining/Suivi)
Règle : une note se ferme **seulement** si toutes les ISC qu'elle cite sont `[x]` dans cet ISA, ou si elle porte une décision Papa explicite (« RETIRÉ Papa », « hors lot, décision Papa 30/11 », « validé sans bandeau »). Pour chacune :
- condition remplie → la passer à `[x]` par ISATool (tick de la ligne ; sinon `replace` en ajoutant « — fermée 30/11 : <ISC citées toutes [x] | décision Papa> au SHA <HEAD> »).
- condition non remplie (ex. une ISC citée encore `[ ]`, ou « écart Papa à situer » sans décision) → **ne rien faire**, la lister dans le rapport avec la raison.
- `Dispatch réel du workflow golden-diff.yml` : hors lot, décision Papa 30/11 → fermer.
- `Leg goldens à fusionner` : fermer seulement si `test/goldens/rider/` est présent au HEAD (vérifier `ls`).
Ne supprimer aucune ligne. Ne toucher aucune claim ISC.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 3473054e0 HEAD`.
2. **ISATool `verify`** sur les 2 ISA ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. Partie 1 puis Partie 2. Avant/après chaque ISA : liste des ID identique ; comptes `[x]`/`[ ]` notés.
4. Commit `chore(isa): F fermer retirés lot + notes MS — rider`. **git push**. **STOP**.

## Anti
Pas de code, pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Doute → ne coche pas, liste-le. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, verify OK, lignes fermées (avec raison), lignes laissées ouvertes (avec raison), comptes avant/après des 2 ISA.
