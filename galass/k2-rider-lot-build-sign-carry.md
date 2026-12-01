# K2 (Rider lot) — build no-op + signature carry étape 4 (débloquer verify)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` (22/22).

**ATTENTION périmètre** : cette branche est partagée avec l'ISA Rider MS (`MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`). Ce job touche **UNIQUEMENT** l'ISA Rider lot — ne JAMAIS lire/modifier `MEMORY/WORK/20261006-galass-rider-multistop/` ni son carry.

## Diagnostic (déjà établi, ne pas réinterpréter)
`fullrun-carry.json` de l'ISA Rider lot ne porte que les étapes 1-3 (signées le 2026-11-28, HEAD `444da633`). **Aucune étape 4 (build) n'a jamais été signée.** Même cause que sur Rider MS et Driver lot.

## Scope strict — AUCUN code, AUCUNE coche ISC
1. `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md --start-step vera --chain-phase vera --details` puis `--start-step build --chain-phase build --details` : si l'un des deux signale `codes` non vide (scope périmé depuis le 28/11 — probable, plusieurs jours d'écart), **re-signer d'abord les étapes 1-3** (vera+serena) au HEAD actuel avec `FullRunCarry.exportCarry`, commit `wip(carry)` séparé, PUIS continuer à l'étape 2.
2. Si `--start-step build` est déjà ouvert (`codes: aucun`) : confirmer qu'il n'y a aucune claim ouverte en périmètre (22/22 déjà coché). `flutter test` (suite complète) pour confirmer l'absence de régression. Flutter 3.44.8 hors dépôt si besoin.
3. Si vert : `HEAD=$(git rev-parse HEAD)`, ajouter l'étape 4 signée `pass` ancrée sur `$HEAD` au carry existant. Commit `wip(carry): build PASS — carry signé étape 4 (HEAD $HEAD) — rider lot`. **git push**.
4. **Vérification obligatoire** : `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md --start-step verify --chain-phase verify --details` → doit afficher `codes: aucun`. Si ce n'est toujours pas le cas, rapporter l'erreur exacte, ne rien inventer.

## Anti
Pas de code touché (lib/, test/ en lecture seule). Pas de coche/décoche ISC. Pas touché à l'ISA Rider MS ni à son carry. Pas de secret affiché. Pas de main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`. Puis : résultat `flutter test`, SHA avant/après, sortie exacte du préflight verify final (codes), PROUVÉ vs INTERPRÉTÉ.
