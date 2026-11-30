# C3 — Driver lot : ticks caméra ISC-21, 21.1, 21.2, 21.3 (ISATool)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip docs ≥ `c6958dc` ; code testé = `c4670de`, ancêtre).
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Scope strict
Cocher **uniquement** : ISC-21, ISC-21.1, ISC-21.2, ISC-21.3.
**Ne PAS cocher ISC-21.4** (preuve backend PHPUnit = PR #29 en brouillon, non mergée ; décision `.JPG` en attente Papa). **Ne PAS toucher ISC-85, ISC-22*, Bridge-***, ni aucune autre case. Aucun `replace`. Pas de refactor, pas de nouvelle UI.

## Ordre obligatoire (anti-timeout)
1. Preuve verte, une seule commande :
   `flutter test test/core/camera`
   (attendu : tous verts ; fichiers profile_camera, vehicle_docs_camera, license_camera, camera_denied, capture_size). Si **un seul test est rouge → STOP**, aucun tick, rapport.
2. `git rev-parse HEAD` et vérifier que `c4670de` est ancêtre de HEAD (`git merge-base --is-ancestor c4670de HEAD`).
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. **ISATool tick**, dans cet ordre, une evidence chacun :
   - ISC-21 : `flutter test test/core/camera/profile_camera_test.dart` vert au SHA HEAD.
   - ISC-21.1 : `vehicle_docs_camera_test.dart` vert au SHA HEAD.
   - ISC-21.2 : `license_camera_test.dart` vert au SHA HEAD ; Artemis lot PASS 11/11 run 46411955748.
   - ISC-21.3 : `camera_denied_test.dart` vert au SHA HEAD ; Artemis lot PASS 11/11 run 46411955748.
   Evidence = nom du test + résultat de la commande de l'étape 1 + SHA. Pas de capture inventée.
5. Vérifier : exactement **4** cases passées de `[ ]` à `[x]`, aucune autre ; `progress:` recalculé par l'outil.
6. Commit `chore(isa): C3 ticks caméra ISC-21..21.3 — driver lot`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret, jeton ou adresse serveur. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat `flutter test` (nombre de tests), verify OK, 4 IDs cochés, progress avant/après, ambiguës.
