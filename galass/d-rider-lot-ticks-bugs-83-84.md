# D (Rider) — Rider lot : ticks bugs ISC-83, ISC-83.2, ISC-84 (ISATool)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (tip ≥ `f42103c` ; merge PR #37 = `b9d7b2a`, ancêtre).
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.
Preuves déjà versionnées (rouge puis vert) : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/_ephemeral/EV-lotbugs-20261130/` — `ISC-83-R14*.txt`, `ISC-83-2-R5*.txt`, `ISC-84-R13.txt`.

## Scope strict
Cocher **uniquement** ISC-83, ISC-83.2, ISC-84.
ISC-83.1 et ISC-84.1 sont **déjà `[x]`** : ne pas retick. Aucune autre case. Aucun `replace`.

## Ordre obligatoire (anti-timeout)
1. Preuve verte (3 fichiers, une commande) :
   `flutter test test/data/controller/ride/ride_map_roundtrip_test.dart test/presentation/screens/ride/no_driver_fr_screen_test.dart test/presentation/screens/payment/payment_state_latency_test.dart`
   **Un seul test rouge → STOP**, aucun tick, rapport. (Ne PAS lancer les goldens.)
2. `git rev-parse HEAD` ; `git merge-base --is-ancestor b9d7b2a HEAD`.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. **ISATool tick**, une evidence chacun (fichier de test + résultat étape 1 + SHA HEAD pour `[@sha]` + renvoi au fichier EV rouge→vert) :
   - ISC-83 : `ride_map_roundtrip_test.dart` vert ; EV `ISC-83-R14.txt` (ROUGE avant correctif, VERT après).
   - ISC-83.2 : `no_driver_fr_screen_test.dart` vert ; EV `ISC-83-2-R5.txt` (ROUGE puis VERT).
   - ISC-84 : `payment_state_latency_test.dart` vert ; EV `ISC-84-R13.txt` (ROUGE puis VERT, ≤ 5 s).
5. Vérifier : exactement **3** cases `[ ]`→`[x]`, aucune autre ; `progress:` recalculé par l'outil.
6. Commit `chore(isa): D ticks bugs ISC-83/83.2/84 — rider lot`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`, pas de goldens. Pas de secret, jeton, adresse serveur. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat `flutter test` (nb tests), verify OK, 3 IDs cochés, progress avant/après, ambiguës.
