# F1 (backend MS) — fermer hors lot, retirés et conteneurs (ISATool)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `8b948db7e`).
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.

## À fermer (ISATool tick, evidence = raison ci-dessous + `[@sha HEAD]`)
- ISC-61.1 à ISC-61.7 : « hors lot, décision Papa 30/11 (notifs téléphone sorties du lot) ».
- ISC-61 (conteneur SPLIT) : seulement après 61.1–61.7 → « conteneur fermé : enfants 61.1–61.7 tous fermés (hors lot) ».
- Bridge-F5-2 : « hors lot (V2), décision Papa 30/11 ».
- ISC-31 : « DROPPED — retiré par construction (régression PHPUnit = job CI F1 ; smoke = ISC-24.1/24.2) ».
- ISC-24 (conteneur) : « enfants ISC-24.1 et 24.2 cochés » — vérifier qu'ils sont `[x]`, sinon ne pas cocher.
- ISC-52 (conteneur) : « enfants ISC-52.1–52.4 cochés » — vérifier, sinon ne pas cocher.
- Anti-F18-1 et ISC-F18-1b : « diag Artemis multistop non livrable produit, remplacé par des tests (décision Papa 30/11) ».

## Ne PAS toucher
ISC-21, ISC-22, ISC-22.1, ISC-39.1, ISC-39.2, ISC-56, ISC-56.1, Bridge-F4-1, Bridge-F4-3, ISC-F4-6, Bridge-F17-3, ISC-F17-4, ISC-F18-2, et toutes les notes en gras (`- [ ] **...**`).

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 8b948db7e HEAD`.
2. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. Ticks dans l'ordre ci-dessus. Liste des ID avant/après identique ; nombre de `[ ]`→`[x]` = nombre de lignes cochées (attendu 14 max).
4. Commit `chore(isa): F1 fermer hors lot + retirés + conteneurs — backend MS`. **git push**. **STOP**.

## Anti
Pas de code. Pas de secret. Pas main/merge/force/reset/revert. Doute → ne coche pas. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, verify OK, ID cochés, comptes avant/après.
