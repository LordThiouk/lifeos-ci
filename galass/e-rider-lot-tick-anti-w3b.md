# E (Rider) — Rider lot : tick ANTI-W3B (ISATool)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (tip ≥ `644ddd3`).
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.

## Scope strict
Cocher **uniquement** ANTI-W3B (« aucune case ISC-76/83/83.1/83.2/84/84.1 n'est cochée sans preuve outil nommée "test automatique vert nommé" »). Aucune autre case. Aucun `replace`.

## Ordre obligatoire
1. Pour chacun de ISC-76, 83, 83.1, 83.2, 84, 84.1 : vérifier qu'il est `[x]` ET que la section Evidence/Verification contient une ligne de preuve avec un **nom de fichier de test** + résultat PASS. Un seul manquant → STOP, aucun tick, rapport (liste des manquants).
2. Relancer les tests nommés (une commande) : `flutter test test/presentation/location/fast_typing_test.dart test/data/controller/ride/ride_map_roundtrip_test.dart test/presentation/screens/ride/no_driver_fr_screen_test.dart test/presentation/screens/payment/payment_state_latency_test.dart` + les fichiers de test cités pour ISC-83.1 et 84.1. Un rouge → STOP. Pas de goldens.
3. `git rev-parse HEAD`.
4. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
5. **ISATool tick** ANTI-W3B : evidence = tableau « ISC → fichier de test → PASS » + SHA HEAD pour `[@sha]`.
6. Vérifier : exactement **1** case `[ ]`→`[x]` ; `progress:` recalculé.
7. Commit `chore(isa): E tick ANTI-W3B — rider lot`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultats flutter test, tableau des 6 preuves, verify OK, progress avant/après.
