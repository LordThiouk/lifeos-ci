# K3 (Backend lot) — build no-op + signature carry étape 4 (débloquer verify)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (57/57 attendu après ISC-50).

**ATTENTION périmètre** : cette branche est partagée avec l'ISA Backend MS (`MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`). Ce job touche **UNIQUEMENT** l'ISA Backend lot — ne JAMAIS lire/modifier le dossier Backend MS ni son carry.

## Diagnostic (déjà établi, ne pas réinterpréter)
`fullrun-carry.json` de l'ISA Backend lot ne porte que les étapes 1-3 (signées le 2026-11-28, sans sha d'ancrage enregistré). **Aucune étape 4 (build) n'a jamais été signée.**

## Scope strict — AUCUN code, AUCUNE coche ISC
1. Confirmer d'abord `ISATool verify` sur l'ISA Backend lot → `progress: 57/57` attendu (ISC-50 doit être déjà coché par le job précédent). Si ce n'est pas 57/57, STOP et rapporter.
2. `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --start-step vera --chain-phase vera --details` puis `--start-step build --chain-phase build --details` : si l'un des deux signale `codes` non vide, **re-signer d'abord les étapes 1-3** (vera+serena) au HEAD actuel avec `FullRunCarry.exportCarry`, commit `wip(carry)` séparé, PUIS continuer à l'étape 3.
3. Si `--start-step build` est déjà ouvert (`codes: aucun`) : confirmer qu'il n'y a aucune claim ouverte en périmètre. `php artisan test` (suite complète) pour confirmer l'absence de régression.
4. Si vert : `HEAD=$(git rev-parse HEAD)`, ajouter l'étape 4 signée `pass` ancrée sur `$HEAD` au carry existant. Commit `wip(carry): build PASS — carry signé étape 4 (HEAD $HEAD) — backend lot`. **git push**.
5. **Vérification obligatoire** : `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --start-step verify --chain-phase verify --details` → doit afficher `codes: aucun`. Si ce n'est toujours pas le cas, rapporter l'erreur exacte, ne rien inventer.

## Anti
Pas de code touché (app/, tests/ en lecture seule). Pas de coche/décoche ISC. Pas touché à l'ISA Backend MS ni à son carry. Pas de secret affiché. Pas de main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`. Puis : résultat tests, SHA avant/après, sortie exacte du préflight verify final (codes), PROUVÉ vs INTERPRÉTÉ.
