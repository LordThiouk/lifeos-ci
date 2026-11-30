# D (Driver, suite) — Driver lot : tick ISC-82.1 (verdict OBSOLÈTE, décision Papa 30/11)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip = résultat du job « D Driver » ISC-80/81/82 ; merge PR #19 = `c4670de`).
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.
Décision Papa 30/11 16:11 : **ISC-82.1 → OBSOLÈTE** (D-12 non reproduit, test du bon comportement vert), comme ISC-80.1 et ISC-81.1.

## Scope strict
Cocher **uniquement ISC-82.1**. Aucune autre case. Aucun `replace`. Si ISC-82 n'est pas déjà `[x]` (job précédent non terminé) → **STOP**, rapport.

## Ordre obligatoire
1. Preuve verte : `flutter test test/presentation/dispatch/single_offer_surface_test.dart` — **rouge → STOP**.
2. Vérifier la ligne D-12 de `docs/BUGS.md` : statut OBSOLÈTE (la citer). Absente ou autre statut → **STOP**, rapport.
3. `git rev-parse HEAD` ; `git merge-base --is-ancestor c4670de HEAD`.
4. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
5. **ISATool tick ISC-82.1**, evidence : `single_offer_surface_test.dart` vert au SHA HEAD ; fichier EV `_ephemeral/EV-lotbugs-20261130/ISC-82.md` ; `docs/BUGS.md` D-12 = OBSOLÈTE ; décision Papa 30/11 16:11 ; `[@sha]` = HEAD.
6. Vérifier : exactement **1** case `[ ]`→`[x]` ; `progress:` recalculé.
7. Commit `chore(isa): D tick ISC-82.1 OBSOLÈTE — driver lot`. **git push**. **STOP**.

## Anti
Pas de build/run. Pas de secret, jeton, adresse serveur. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat test, ligne BUGS.md citée, verify OK, ID coché, progress avant/après.
