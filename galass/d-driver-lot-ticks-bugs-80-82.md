# D (Driver) — Driver lot : ticks bugs ISC-80, ISC-81, ISC-82 (ISATool)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip ≥ `97c1e1b` ; merge PR #19 = `c4670de`, tests bugs = `295c27c`, ancêtres).
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.
Preuves déjà versionnées : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/_ephemeral/EV-lotbugs-20261130/` (SUMMARY.md, ISC-80.md, ISC-81.md, ISC-82.md). Verdicts : OBSOLÈTE (test du bon comportement déjà vert).

## Scope strict
Cocher **uniquement** ISC-80, ISC-81, ISC-82.
**Ne PAS cocher ISC-82.1** (décision Papa en attente), ni ISC-21.4, ni aucune autre case. Aucun `replace`.

## Ordre obligatoire (anti-timeout)
1. Preuve verte (3 fichiers, une commande) :
   `flutter test test/data/services/foreground_location_boot_test.dart test/presentation/dispatch/offer_countdown_test.dart test/presentation/dispatch/single_offer_surface_test.dart`
   **Un seul test rouge → STOP**, aucun tick, rapport.
2. `git rev-parse HEAD` ; `git merge-base --is-ancestor c4670de HEAD`.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. **ISATool tick**, une evidence chacun (nom du fichier de test + résultat étape 1 + SHA HEAD pour `[@sha]` + renvoi au fichier EV) :
   - ISC-80 : `foreground_location_boot_test.dart` vert ; EV `ISC-80.md` ; verdict OBSOLÈTE.
   - ISC-81 : `offer_countdown_test.dart` vert ; EV `ISC-81.md` ; verdict OBSOLÈTE.
   - ISC-82 : `single_offer_surface_test.dart` vert ; EV `ISC-82.md` ; verdict OBSOLÈTE.
5. Vérifier : exactement **3** cases `[ ]`→`[x]`, aucune autre ; `progress:` recalculé par l'outil.
6. Commit `chore(isa): D ticks bugs ISC-80/81/82 — driver lot`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret, jeton, adresse serveur. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat `flutter test` (nb tests), verify OK, 3 IDs cochés, progress avant/après, ambiguës.
