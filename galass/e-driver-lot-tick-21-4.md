# E (Driver) — Driver lot : tick ISC-21.4 (ISATool)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip ≥ `f636f6e`). Code testé = `c4670de`, ancêtre.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Scope strict
Cocher **uniquement** ISC-21.4. Aucune autre case. Aucun `replace`.
Preuve backend : PR `Galass_backend` #29 **mergée** dans l'intégration backend (merge `58cc3d8b3`) : `DriverVerificationCameraUploadTest.php`, 8 tests PHPUnit verts (upload caméra JPG/JPEG/PNG accepté, `.exe` refusé, `.JPG` accepté sur les deux routes de vérification).

## Ordre obligatoire (anti-timeout)
1. Preuve verte : `flutter test test/core/camera/capture_size_test.dart`. Un rouge → STOP, aucun tick. Pas de goldens.
2. `git rev-parse HEAD` ; `git merge-base --is-ancestor c4670de HEAD`.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. **ISATool tick** ISC-21.4, une evidence : test client (nom + résultat étape 1 + SHA HEAD pour `[@sha]`) + « PHPUnit upload backend : PR #29 mergée `58cc3d8b3`, 8 tests verts, voir DriverVerificationCameraUploadTest.php ».
5. Vérifier : exactement **1** case `[ ]`→`[x]` ; `progress:` recalculé par l'outil.
6. Commit `chore(isa): E tick ISC-21.4 — driver lot`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat `flutter test`, verify OK, ID coché, progress avant/après.
