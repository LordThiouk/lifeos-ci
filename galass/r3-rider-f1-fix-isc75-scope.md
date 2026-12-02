# R3 (Rider) — Lot client F1 : corriger le périmètre de l'ISC-75 (branche d'intégration, pas main)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`, feature **F1 · Bugs carte / adresse / tarif (R-\*)**.

## Contexte (verify Silas du 2026-12-02, verdict fail sur ISC-75 — ne pas réinterpréter le reste de F1, déjà PASS)

Le correctif R8-5 (`3a3731e`, groupe de test `test/unit/multistop_fare_test.dart:221`) existe bien et est vert, mais **uniquement sur la branche d'intégration `integration/rider-ms-lot-20261129`** — `git branch -a --contains 3a3731e` ne liste pas `origin/main`. L'ISC-75 tel que rédigé dans l'ISA dit « sur le main du Rider », ce qui est faux : Papa a décidé qu'on ne pousse rien sur main pour ce correctif. Le périmètre de la preuve, pas le code, est à corriger.

Deux citations `docs/BUGS.md:14-15` décrivent aussi ISC-83 et ISC-83.2 comme R-14/R-5, alors que F1 les définit comme R-6 (run7) — à corriger de la même manière.

## À faire

1. Via `ISATool.ts` (jamais d'édition à la main) : corrige le texte de la claim ISC-75 dans l'ISA pour dire explicitement que la preuve porte sur la branche d'intégration `integration/rider-ms-lot-20261129` (SHA `3a3731e`), pas sur `main`. Cite le fichier/lignes exacts (`lib/data/controller/home/home_controller.dart:464-478`, `test/unit/multistop_fare_test.dart:221`).
2. `docs/BUGS.md:14` : corriger la description d'ISC-83 pour référencer R-6 (run7) et le test réel `test/presentation/ride/ride_map_roundtrip_test.dart`, pas R-14.
3. `docs/BUGS.md:15` : corriger la description d'ISC-83.2 pour référencer R-6 (run7) et le test réel `test/presentation/ride/no_driver_fr_screen_test.dart`, pas R-5.
4. `ISATool.ts verify` avant et après toute écriture sur l'ISA.
5. `git diff` : uniquement la claim ISC-75 dans l'ISA et les deux lignes `docs/BUGS.md:14-15`. Rien d'autre ne bouge (ISC-62 à ISC-76, ISC-83/83.1/83.2 restent déjà PASS, ne pas y toucher).
6. Commit clair, **push sur la branche d'intégration**. **Ne pousse rien sur `main`/`master`. Pas de merge.**

## Anti
Pas de secret affiché. Pas de merge, pas de force-push, pas de reset, pas de push sur main. Quota/timeout → écris ce qui est fait et ce qui manque dans `/tmp/task_done.md`, `{"status":"fail"}`.

## Après
`/tmp/task_done.md` : SHA HEAD, texte final de la claim ISC-75, confirmation des 2 corrections BUGS.md.
