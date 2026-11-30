# E (Rider) — Rider lot : tick ISC-50.1 (ISATool)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (tip ≥ `786ed79`, merge PR #38 qui contient le correctif de `MyUtils.maskSensitiveInformation` et son test).
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.

## Scope strict
Cocher **uniquement** ISC-50.1. Aucune autre case (ISC-50 est déjà `[x]`). Aucun `replace`.

## Ordre obligatoire (anti-timeout)
1. Preuve verte : `flutter test test/core/utils/mask_sensitive_information_test.dart` (3 tests). Un rouge → STOP, aucun tick. Pas de goldens.
2. `git rev-parse HEAD` ; `git merge-base --is-ancestor 786ed79 HEAD`.
3. Preuve « rouge avant » : `git show 786ed79^1:lib/core/utils/util.dart` contient `replaceRange(5, maskLength, mask)` (ancien code) ; le fichier actuel contient `replaceRange(5, 5 + maskLength, mask)`. Citer les deux lignes dans l'evidence.
4. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
5. **ISATool tick** ISC-50.1, une evidence (test + résultat étape 1 + SHA HEAD pour `[@sha]` + lignes avant/après).
6. Vérifier : exactement **1** case `[ ]`→`[x]` ; `progress:` recalculé par l'outil.
7. Commit `chore(isa): E tick ISC-50.1 masque OTP — rider lot`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat `flutter test`, verify OK, ID coché, progress avant/après.
