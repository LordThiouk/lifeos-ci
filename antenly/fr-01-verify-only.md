# VERIFY PUR — LECTURE SEULE ABSOLUE — antenly fr-01 (PR #53)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête figée attendue `9d40a4ee03ad3f072c5d20be212178394f707c43`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Ce prompt sert uniquement à VÉRIFIER la feature qui t'est assignée (F1, F2, F5 ou F6), dans ton seul rôle (revue de code, Silas ou audit Forge). Ce n'est PAS un prompt de build ni de clôture : n'écris, ne corrige et ne clôture rien.

## 1. Lecture seule stricte (impératif)
- Ne modifie, ne crée et ne supprime AUCUN fichier du dépôt (ni code, ni test, ni ISA, ni rapport dans le dépôt).
- AUCUN `git add`, AUCUN `git commit`, AUCUN `git push`, aucune création de branche. La tête `9d40a4ee` ne doit jamais bouger (un commit local provoque `HEAD a bougé` et bloque la cellule).
- Le seul fichier que tu écris est `/tmp/task_done.md` (hors dépôt).
- Ne coche, ne décoche, n'exclus et ne signe aucune ISC. Ne lance ni build, ni max, ni human-tick.

## 2. Phase attendue
- `phase: verify` dans le frontmatter de `ISA.md` est **ATTENDU et NORMAL** à ce stade. Règle de Papa (2026-12-20) : une ISA ne passe en `phase: complete` qu'après que `verify` ET `max` soient tous les deux passés.
- Ne bloque JAMAIS pour `phase: verify`, et ne modifie jamais la phase.

## 3. Périmètre MVP
- Progression `20/23`. Les 4 ISC MVP `ISC-1`, `ISC-2`, `ISC-3`, `ISC-20` sont cochées `[x]` et signées `HUMAIN` (human-tick run 50580223763).
- `ISC-5`, `ISC-6`, `ISC-8` restent `[ ]` : reportées phase-2, hors MVP. C'est attendu : ne bloque pas pour elles.
- Les ~16 Go bruts du soak live 24 h v3 sont hors dépôt (VPS de soak) ; leur résumé vérifié est consigné dans `Verification`, et la décision cadence du 2026-12-20 (10 s par défaut / 30 s levier éco) dans `Decisions`. L'absence des données brutes dans le dépôt n'est pas un motif de BLOCK.

## 4. Contrôles attendus (sorties brutes dans /tmp/task_done.md)
- `bun LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` → attendu 0 erreur (pas de `provenance-mismatch`).
- `ISAGate.ts` sur l'ISA → 0 hard ; CheckCompleteness → 0 erreur.
- Les 4 signatures `HUMAIN` de `ISC-1`, `ISC-2`, `ISC-3`, `ISC-20` sont présentes et valides.
- `git rev-parse HEAD` = `9d40a4ee03ad3f072c5d20be212178394f707c43` et `git status --porcelain` vide, au début et à la fin.
- Le code de la feature assignée correspond à ses ISC (lecture du code et des tests).

## 5. Tests bruts réels (impératif, pour chaque feature F1, F2, F5, F6)
- Déclare explicitement dans /tmp/task_done.md une ligne commençant par `verify-test-cmd:` avec la commande exécutée, par exemple :
  `verify-test-cmd: uv run --project api pytest api/tests/ingest -q`
  (à défaut : `verify-test-cmd: PYTHONPATH=api/src python3 -m pytest api/tests/ingest -q`).
- Exécute TOI-MÊME cette commande dans ce job, depuis la racine du dépôt, sans cache ni résultat repris d'un run précédent, et colle sa sortie BRUTE complète (ligne « test session starts », résultats, résumé « N passed » / « N failed »).
- Sans sortie brute des tests, ou avec un test FAILED : verdict fail.

## 6. Verdict
Verdict clair `PASS` ou `FAIL`, avec preuves brutes (fichier:ligne).

## Règles
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties, le rapport ou les commentaires.

## /tmp/task_done.md
1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis : verdict PASS/FAIL, HEAD et `git status` avant/après, sorties brutes `ISATool verify` / `ISAGate` / CheckCompleteness, état des 4 signatures HUMAIN, la ligne `verify-test-cmd:` et la sortie brute complète des tests.
