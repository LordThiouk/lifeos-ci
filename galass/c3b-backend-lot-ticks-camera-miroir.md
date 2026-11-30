# C3b — Backend lot : miroir des ticks caméra (ISC-21, 21.1, 21.2, 21.3, ISC-85) (ISATool)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `4d8c4bdb0`).
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Contexte (déjà prouvé ailleurs, ne pas refaire)
- Driver lot : ISC-21, 21.1, 21.2, 21.3 cochés par ISATool, commit `97c1e1b` sur `Galass_Driver@integration/driver-ms-lot-20261129` ; `flutter test test/core/camera` 23/23 PASS au SHA `c6958dc` ; Artemis lot PASS 11/11 run 46411955748 (21.2, 21.3).
- Rider lot : ISC-85 déjà coché dans `Galass_Rider@integration/rider-ms-lot-20261129` (ISA `2026-11-22-galass-rider-lot-client`), commit ISA `d293b92`/`f42103c` ; test `rider_profile_camera_test`.
- Ces ISA enfants sont la source de vérité ; ici on **reflète** (miroir) sans rejouer de test mobile.

## Scope strict
Cocher **uniquement** : ISC-21, ISC-21.1, ISC-21.2, ISC-21.3, ISC-85 (**occurrence Features uniquement**, celle qui est dans la liste des critères ; **ne pas toucher** le doublon ISC-85 en fin de fichier — le lister).
**Ne PAS cocher ISC-21.4** (PR backend #29 non mergée). Pas Bridge-*, pas ISC-22*, pas d'autre case. Aucun `replace`.
Si un ID est ambigu pour l'outil → **STOP**, aucun tick, rapport.

## Ordre obligatoire
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 4d8c4bdb0 HEAD`.
2. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. **ISATool tick** (une evidence chacun, texte = référence croisée + SHA backend HEAD pour `[@sha]`) :
   - ISC-21 / 21.1 / 21.2 / 21.3 : « miroir de Galass_Driver ISA lot, commit 97c1e1b (ISC-21..21.3 cochés) ; flutter test test/core/camera 23/23 PASS à c6958dc ; Artemis lot 11/11 run 46411955748 pour 21.2/21.3 ».
   - ISC-85 : « miroir de Galass_Rider ISA lot (ISC-85 coché) ; rider_profile_camera_test vert ; Artemis lot 11/11 run 46411955748 ».
4. Vérifier : exactement **5** cases `[ ]`→`[x]`, aucune autre ; `progress:` recalculé par l'outil.
5. Commit `chore(isa): C3b miroir ticks caméra ISC-21..21.3 + ISC-85 — backend lot`. **git push**. **STOP**.

## Anti
Pas de `flutter`/`gradle`/build. Pas de secret, jeton, adresse serveur. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, verify OK, 5 IDs cochés, progress avant/après, ambiguës (dont doublon ISC-85).
