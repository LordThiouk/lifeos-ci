# F8 (Rider MS) — build no-op + signature carry étape 4 (débloquer verify)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

## Diagnostic (déjà établi, ne pas réinterpréter)
Vera5 a re-signé les étapes 1 (scaffold), 2 (vera) et 3 (serena) du carry — confirmé (commit `f53d9ea796`). Mais **aucune étape 4 (build) n'a jamais été signée** : un run `fr-build-forge-code.yml` classique ne signe pas automatiquement le carry (règle déjà établie). Résultat : `FullRunPreflight --start-step verify` redescend systématiquement à « porte build » (codes 2,3), confirmé sur 3 jobs verify qui ont échoué instantanément (code-review, silas, forge-audit — tous `préflight code 2` avant toute dépense opencode).
Le préflight `--start-step build` lui-même est **déjà ouvert** (`codes: aucun`) — il n'y a rien à construire en périmètre. Il manque juste la **signature** de cette étape.

## Scope strict — AUCUN code, AUCUNE coche ISC
1. `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --start-step build --chain-phase build --details` → confirmer `codes: aucun` (0 claim ouverte en périmètre). Si ce n'est PAS le cas (claims ouvertes à construire), **STOP**, ne rien signer, rapporter les claims ouvertes à Papa.
2. `flutter test` (suite complète) pour confirmer l'absence de régression sur l'état actuel. Flutter 3.44.8 hors dépôt si besoin (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, restaurer `pubspec.lock`). **Ne PAS** lancer `flutter build`/`flutter run`/gradle (interdit sur la box).
3. Si la suite est verte (ou échecs déjà documentés comme préexistants dans l'ISA — vérifier avant de conclure) :
   - `HEAD=$(git rev-parse HEAD)`
   - Relire le `fullrun-carry.json` existant (étapes 1,2,3 déjà signées) et **ajouter l'étape 4** signée `pass`, ancrée sur `$HEAD`, en réutilisant `scope_fp`/`progress_fp` actuels (mêmes fonctions que Vera5 : `criteriaFingerprintDetail`, `progressFingerprint` du module `FullRunCarry.ts`) — NE PAS toucher aux étapes 1,2,3 déjà signées (les reprendre telles quelles dans l'appel `exportCarry`, sha inchangé pour elles).
   - Commit `wip(carry): build PASS — carry signé étape 4 (HEAD $HEAD), rien à construire en périmètre`. **git push**.
4. **Vérification obligatoire avant de conclure** : relancer `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --start-step verify --chain-phase verify --details` → doit afficher `codes: aucun` (porte verify ouverte). Si ce n'est toujours pas le cas, rapporter l'erreur exacte, ne rien inventer, **ne pas** retenter une signature supplémentaire sans comprendre pourquoi.

## Anti
Pas de code touché (lib/, test/ en écriture interdits — lecture seule pour `flutter test`). Pas de coche/décoche ISC. Pas de secret affiché. Pas de main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`. Puis : résultat `flutter test`, SHA avant/après, sortie exacte du préflight verify final (codes), PROUVÉ vs INTERPRÉTÉ.
