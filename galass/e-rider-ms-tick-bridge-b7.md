# E (Rider MS) — tick Bridge-B7 (ISATool)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (tip ≥ `82d5cda`).
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` (ligne `- [ ] **Bridge-B7** — goldens validés par Papa verts en flutter test à la pointe d'intégration, sans bandeau.`).

## Scope strict
Cocher **uniquement** Bridge-B7. Aucune autre case. Aucun `replace`. **Ne PAS régénérer les goldens** (aucun `--update-goldens`) ; ne modifier aucun PNG.

## Ordre obligatoire
1. `flutter test test/goldens` → attendu **10/10 PASS** (vérifié par l'opérateur à `82d5cda`). Un rouge → STOP, aucun tick. `git status` doit rester propre (aucun PNG modifié, aucun dossier `failures/` neuf suivi).
2. `git rev-parse HEAD`.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. **ISATool tick** Bridge-B7 : evidence = « flutter test test/goldens 10/10 PASS au SHA HEAD ; goldens validés par Papa inchangés ; sans bandeau (décision Papa 30/11) » + `[@sha]`.
5. Vérifier : exactement **1** case `[ ]`→`[x]` ; `progress:` recalculé par l'outil.
6. Commit `chore(isa): E tick Bridge-B7 goldens — rider MS`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat flutter test, verify OK, ID coché, progress avant/après.
