# E (backend) — backend lot : miroir ticks ISC-21.4, 80, 81, 82, 82.1, 83, 83.2, 84 (ISATool)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `58cc3d8b3`, merge PR #29).
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Scope strict
Cocher **uniquement** : ISC-21.4, ISC-80, ISC-81, ISC-82, ISC-82.1, ISC-83, ISC-83.2, ISC-84 (8 cases).
ISC-83.1 et ISC-84.1 sont déjà `[x]`. Il existe un **doublon ISC-85** en fin de fichier : ne pas y toucher. Aucune autre case, aucun `replace`.

## Preuves (miroir, déjà versionnées dans les ISA enfants — ne rien inventer)
- ISC-21.4 : `core/tests/Feature/Api/DriverVerificationCameraUploadTest.php` (PR #29). À prouver ici.
- ISC-80, 81, 82 : verdict OBSOLÈTE, tests Driver verts 38/38 au SHA `97c1e1b` ; tick Driver `e9251cb`. ISC-82.1 : tick Driver `f636f6e` (8/8 PASS).
- ISC-83, 83.2, 84 : tests Rider verts, tick Rider `5913727`.
Ces SHA sont dans les dépôts `Galass_Driver` / `Galass_Rider` (non clonés ici) : les citer tels quels dans l'evidence.

## Ordre obligatoire (anti-timeout)
1. Preuve verte ISC-21.4 : `cd core && php vendor/bin/phpunit tests/Feature/Api/DriverVerificationCameraUploadTest.php` (8 tests). Un rouge → ne PAS cocher ISC-21.4 ; les 7 autres restent possibles.
2. `git rev-parse HEAD` ; `git merge-base --is-ancestor 58cc3d8b3 HEAD`.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. **ISATool tick**, une evidence chacun (ISC-21.4 : PHPUnit + SHA HEAD ; autres : renvoi au tick enfant ci-dessus, `[@sha]` = SHA du tick enfant).
5. Vérifier : exactement **8** cases `[ ]`→`[x]` (7 si ISC-21.4 rouge), aucune autre ; `progress:` recalculé par l'outil.
6. Commit `chore(isa): E miroir ticks bugs + ISC-21.4 — backend lot`. **git push**. **STOP**.

## Anti
Pas de secret. Pas main/merge/force/reset/revert. Pas d'image de test laissée (nettoyer `core/assets/images/driver/*.jpg` non suivis). Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat PHPUnit, verify OK, IDs cochés, progress avant/après.
