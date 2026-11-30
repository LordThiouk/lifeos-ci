# F (backend MS) — cocher 4 claims prouvées par les tests F3 (ISATool, bun)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `c0e356dfc`, merge PR #31 des tests F3). ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.

## Décision / preuve (Papa 30/11 23:41 : « si revue bonne merge »)
Tests mergés au SHA `c0e356dfc` : `core/tests/Feature/MultiStop/MultiStopRiderStopsCompositionTest.php` (Bridge-F4-1), `RiderMultiStopProgressionContractTest.php` (Bridge-F17-3 et ISC-F17-4), `DriverRideStartStatusTest.php` (ISC-F18-2). Revue opencode (run 46536958825) : tests verts sur code propre, 5 mutations tuées. Réserve à écrire : diag Artemis non livrable, preuve = test automatique au SHA d'intégration (comme le texte des claims).

## Scope strict
Cocher **uniquement** ces 4 lignes `- [ ]` : `Bridge-F4-1`, `Bridge-F17-3`, `ISC-F17-4`, `ISC-F18-2`. Aucune autre case, aucun `replace`.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor c0e356dfc HEAD`. Sinon STOP.
2. **`bun <ISATool.ts> verify <ISA>`**. `provenance-mismatch` → **un seul** `adopt`, re-verify ; sinon STOP.
3. Avant : md5 de la liste des ID de claims, nombre de `[x]` et `[ ]`, `progress:`.
4. Pour chaque ID : **ISATool tick** `--isc <ID>` avec evidence « test PHPUnit vert au SHA `c0e356dfc` (<fichier>), revue opencode 46536958825 : 5 mutations tuées ; Papa 30/11 23:41 » + `[@c0e356dfc]`.
5. Après : liste des ID **identique** ; **exactement 4** cases `[ ]`→`[x]` ; `progress:` recalculé ; `verify` OK. Sinon STOP, ne pas pousser.
6. Commit `chore(isa): tick Bridge-F4-1, Bridge-F17-3, ISC-F17-4, ISC-F18-2 — tests F3`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Aucun secret ni adresse serveur affiché. Timeout/quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
SHA HEAD, verify avant/après, 4 lignes avant/après, comptes, md5 des ID. **PROUVÉ** vs **INTERPRÉTÉ**.
