# F (Driver MS) — goldens puis tick Bridge-B7 (ISATool)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip ≥ `0f4939f07`).
ISA : `MEMORY/WORK/20261006-galass-driver-multistop/ISA.md`.
Lignes visées : la claim `- [ ] Bridge-B7: Bridge: goldens validés par Papa verts en flutter test à la pointe d'intégration, sans bandeau...` et la note `- [ ] **Bridge-B7** — décochée Papa 27/11 22:12 ...`.
Règle assouplie (Papa 30/11 11:07) : B7 = goldens validés par Papa verts en `flutter test` au SHA d'intégration, sans bandeau. Même chose que le Rider (B7 coché au commit 644ddd3).

## Scope strict
Uniquement Bridge-B7 (claim + sa note). **Ne PAS régénérer les goldens** (aucun `--update-goldens`), ne modifier aucun PNG.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 0f4939f07 HEAD`.
2. `flutter test test/goldens` → tout doit être PASS. Un seul rouge → STOP, aucun tick, rapporter le nom du test et l'erreur (tail court). `git status` doit rester propre.
3. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
4. `ISATool tick` Bridge-B7 : evidence = « flutter test test/goldens N/N PASS au SHA HEAD ; goldens validés par Papa 27/11 inchangés ; sans bandeau (décision Papa 30/11) » + `[@sha]`.
5. La note `**Bridge-B7** — décochée…` : la passer à `[x]` avec ISATool si l'outil le permet (tick sur la ligne de note) ; sinon `ISATool replace` pour ajouter en fin de note « — fermée 30/11 : claim Bridge-B7 cochée au SHA <HEAD> » et la signaler dans le rapport. Ne rien supprimer.
6. Vérifier : liste des ID avant/après identique ; seules les lignes B7 ont changé ; `progress:` recalculé.
7. Commit `chore(isa): F tick Bridge-B7 goldens — driver MS`. **git push**. **STOP**.

## Anti
Pas de `flutter build`/`run`. Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat flutter test (N/N), verify OK, lignes changées, progress avant/après.
