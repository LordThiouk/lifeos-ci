# Build/ISA fix — Aligner ISC-22 / ISC-22.1 (tableau Verification) dans Galass_Rider lot-client

## Objectif
Les revues `code-review` et `Silas` sur `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` ont signalé une incohérence interne :
- Dans les critères cochés (lignes ~101-102), `ISC-22` et `ISC-22.1` portent bien la décision Papa du 30/11 : `retiré, décision Papa 30/11 : ISC-22 = Driver seulement`.
- Mais dans le tableau `Verification Criteria` (lignes ~70-71), les lignes `ISC-22` et `ISC-22.1` exigent encore `device` / `flutter-test` + preuves Driver dans ce dépôt Rider.

## Travail à faire (strictement borné, rapide)
1. Mets à jour les lignes `ISC-22` et `ISC-22.1` dans `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` via `ISATool.ts` (avec `ISA_STAMP_KEY` déjà en env CI ; jamais d'édition qui casse la signature) pour que le tableau `Verification Criteria` et la section preuves reflètent fidèlement la décision Papa du 30/11 (« retiré côté Rider — traité uniquement dans `Galass_Driver` »).
2. Vérifie `CheckCompleteness --json` (`status: pass`), re-signe le carry FullRun si nécessaire pour que `start_step=verify` soit ouvert.
3. Vérifie `gitleaks` (0 secret), commite et pousse sur la branche courante (`integration/rider-ms-lot-20261129`, jamais `main`).
4. Écris `/tmp/task_done.md` avec en 1re ligne exacte `{"status":"pass"}` (ou `{"status":"fail"}`), suivi du SHA poussé et du résultat `CheckCompleteness --json`.
