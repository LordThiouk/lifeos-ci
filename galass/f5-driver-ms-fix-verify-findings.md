# F5 (build, Driver MS) — corriger les constats du Verify code-reviewer (ISA uniquement, ISATool/bun)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip `5647fbfd7`). ISA : `MEMORY/WORK/20261006-galass-driver-multistop/ISA.md`.
Décision Papa 01/12 00:17 : si un verify échoue → étape build pour corriger, puis nouveau verify jusqu'à pass (FullRun retry loop).

## Constats à traiter (code-reviewer FAIL/BLOCK, run 46537783689 ; Silas PASS)
1. `ISATool verify` donne `provenance-mismatch` (édition hors outil depuis le re-stamp du 27/11).
2. Preuves citées inexistantes : `test/unit/dispatch_f4_*` (Anti-F5-2) ; `test/unit/ride_map_multistop_test.dart` (ISC-F5-8, ISC-F5-16) → le vrai chemin est `test/data/controller/map/ride_map_multistop_test.dart` ; 5 SHAs absents de l'historique (`740ceb9`, `bbcf104`, `42f5fda`, `9443d49`, `c526ef3`).
3. Preuves périmées : ISC-F5-18 cite les sha256 Flutter 3.50.1 (`62a85977…`/`61ef8930…`) alors que le tip porte la re-baseline 3.44.8 (commit `e9318bb`, option B Papa 28/11) ; Bridge-B7 dit « goldens inchangés » alors que 4 PNG `driver_ride_running_*` ont été re-baselinés le 28/11.
4. `progress: 22/22` alors que 27 cases `[x]` : NE PAS toucher (le calcul ne compte que les `ISC-`).

## Scope strict
Aucun fichier hors `ISA.md` (ni `lib/`, `test/`, goldens, `.fullrun`). Aucun `--update-goldens`. Ne pas cocher/décocher de case. Ne pas changer `phase`. Corriger **par ajout d'évidence/Decisions via ISATool**, jamais en réécrivant le texte d'un claim. Lire l'usage exact (`bun ISATool.ts` sans argument) ; ne pas inventer d'option.

## Ordre
1. `git rev-parse HEAD`, ancêtre de `5647fbfd7`. Sinon STOP.
2. `verify` ; noter md5 des ID de claims, `[x]`/`[ ]`, `progress`, `phase`.
3. Mesurer (commandes outils, sorties brutes) : chemins réels des tests (`git ls-files | grep -E 'dispatch_callkit|ride_map_multistop|multistop_'`) ; `sha256sum` des 2 goldens `stop_1_active`/`stop_2_active` au tip ; `git log --oneline -- test/goldens/driver/goldens` (dont `e9318bb`) ; `git cat-file -t` des 5 SHAs.
4. Ajouter, par ISATool `evidence`/`append` (≥ 20 caractères, avec `[@SHA tip]`), une évidence corrective pour : Anti-F5-2 (vrai chemin), ISC-F5-8 et ISC-F5-16 (vrai chemin), ISC-F5-18 (hashes mesurés au tip, re-baseline 3.44.8 `e9318bb`, décision Papa option B), Bridge-B7 (4 PNG re-baselinés le 28/11, aucun `--update-goldens` depuis). Une entrée `## Decisions` : « 5 ancres SHA introuvables (réécriture d'historique) ; preuves re-mesurées au tip ; tests non rejoués faute de SDK Flutter sur le runner ». Ne PAS affirmer de tests verts non rejoués.
5. Si Flutter est installable hors dépôt sans réseau bloqué, rejouer `flutter test test/goldens/driver` et `test/data/controller/map/ride_map_multistop_test.dart` et citer le résultat ; sinon écrire « non rejoué ».
6. `verify` : si encore `provenance-mismatch` après tes écritures ISATool, **un seul** `adopt`, re-verify. Sinon STOP sans pousser.
7. Contrôles : md5 des ID **identique**, `[x]`/`[ ]` et `phase` inchangés. Sinon STOP, ne pas pousser.
8. Commit `chore(isa): corrige preuves périmées Driver MS (constats verify cr 01/12)`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Aucun secret ni adresse serveur affiché. Timeout/quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
Première ligne `{"status":"pass"}` ou `{"status":"fail"}`. Puis SHA avant/après, verify avant/après, évidences ajoutées, mesures brutes. **PROUVÉ** vs **INTERPRÉTÉ**.
