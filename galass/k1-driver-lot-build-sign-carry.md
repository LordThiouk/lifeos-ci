# K1 (Driver lot) — build no-op + signature carry étape 4 (débloquer verify)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` (27/27).

## Diagnostic (déjà établi, ne pas réinterpréter)
`fullrun-carry.json` ne porte que les étapes 1-3 (signées au HEAD `bc40a5d3`, antérieur au commit human-tick ISC-50 `961852a0`). **Aucune étape 4 (build) n'a jamais été signée.** Même cause que sur Rider MS : un run `fr-build-forge-code.yml` classique ne signe pas automatiquement le carry.

## Scope strict — AUCUN code, AUCUNE coche ISC
1. `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --start-step vera --chain-phase vera --details` puis `--start-step build --chain-phase build --details` : si l'un des deux signale `codes` non vide (scope périmé, criteria changés depuis le 07:46), **re-signer d'abord les étapes 1-3** (vera+serena) au HEAD actuel avec `FullRunCarry.exportCarry` (mêmes fonctions que les jobs précédents : `criteriaFingerprintDetail`, `progressFingerprint`), commit `wip(carry)` séparé, PUIS continuer à l'étape 2.
2. Si `--start-step build` est déjà ouvert (`codes: aucun`) : confirmer qu'il n'y a aucune claim ouverte en périmètre (27/27 déjà coché). `flutter test` (suite complète) pour confirmer l'absence de régression. Flutter 3.44.8 hors dépôt si besoin.
3. Si vert : `HEAD=$(git rev-parse HEAD)`, ajouter l'étape 4 signée `pass` ancrée sur `$HEAD` au carry existant (réutiliser `scope_fp`/`progress_fp` actuels, NE PAS toucher aux étapes 1-3 si elles viennent d'être re-signées à l'étape 1 de ce prompt — sinon les reprendre telles quelles). Commit `wip(carry): build PASS — carry signé étape 4 (HEAD $HEAD) — driver lot`. **git push**.
4. **Vérification obligatoire** : `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --start-step verify --chain-phase verify --details` → doit afficher `codes: aucun`. Si ce n'est toujours pas le cas, rapporter l'erreur exacte, ne rien inventer.

## Anti
Pas de code touché (lib/, test/ en lecture seule). Pas de coche/décoche ISC. Pas de secret affiché. Pas de main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`. Puis : résultat `flutter test`, SHA avant/après, sortie exacte du préflight verify final (codes), PROUVÉ vs INTERPRÉTÉ.
