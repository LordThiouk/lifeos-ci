# Proposition (Papa 06:00) — livelog après `task_done` (NE PAS APPLIQUER)

**Statut :** proposition seule. **Interdit** de modifier `_agent-run.yml` / `test.yml` sans OK Papa.

## Problème observé
Sur F4-21, F4-28, F4-30 : substance souvent faite (tests verts) mais l’agent ne rend pas la main ; le livelog continue / se fige pendant que le démon de push périodique compte encore de l’« activité ». Le plafond `(timeout_minutes − 5)` tue opencode alors que le travail est poussé en WIP `if: always() && !cancelled()`.

## Proposition
Après détection de `/tmp/task_done.md` **et** commit(s) sur la branche cible :
1. Les **battements livelog** (ré-upload du même log / heartbeat démon) **ne comptent plus** comme activité opencode.
2. Un idle-watchdog dédié peut alors tuer opencode proprement (`OC_STATUS=idle`) et laisser la porte push `always()` finaliser — déjà partiellement prévu pour idle-watchdog, mais aujourd’hui le livelog heartbeat empêche le silence.
3. Ne **jamais** `cancel-workflow` depuis Cursor : perd le WIP non poussé.

## Fichiers touchés (si GO plus tard)
- `lifeos-ci` `.github/workflows/_agent-run.yml` (démon livelog / idle)
- éventuellement tests du démon — **pas** `test.yml` produit apps

## Hors
Changer les timeouts par défaut · cancel runs · merge.
