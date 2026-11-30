# E (backend) — backend lot : miroir ticks ISC-22 et ISC-22.1 (ISATool)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `fd03ac237`).
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Scope strict
Cocher **uniquement** ISC-22 et ISC-22.1 (lignes `- [ ] ISC-22:` et `- [ ] ISC-22.1:` vers la ligne 219-220). Aucune autre case. Il existe un doublon ISC-85 en fin de fichier : ne pas y toucher. Aucun `replace`.

## Preuve (miroir, déjà versionnée côté Driver — ne rien inventer)
Le Driver lot a déjà coché ISC-22 et ISC-22.1 (commit Driver `2e2c8dd`, SHA de preuve `3f24e4e`), avec les fichiers `EV-j3j5-20261130/J5-ISC-22.txt` et `J5-ISC-22.1.txt` (branche `evidence/j3j5-20261130`). Run Artemis lot PASS 11/11 : 46411955748. Citer tel quel dans l'evidence ; `[@sha]` = SHA HEAD du backend.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor fd03ac237 HEAD`.
2. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. **ISATool tick** ISC-22 puis ISC-22.1, une evidence chacun (texte ci-dessus).
4. Vérifier : exactement **2** cases `[ ]`→`[x]` ; `progress:` recalculé par l'outil.
5. Commit `chore(isa): E miroir ticks ISC-22/22.1 — backend lot`. **git push**. **STOP**.

## Anti
Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, verify OK, IDs cochés, progress avant/après.
