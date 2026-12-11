# Brick build — reprise feature (lot B)

Tu reprends **une seule feature** ISA déjà partiellement construite.

## Contraintes
- Branche actuelle = `build/<isa>/<feature>-<run_id>` (jamais main/master, jamais la branche PR directement).
- Ne touche **que** les fichiers de cette feature (preuve / anchors ISA).
- **Ne signe pas** et **ne crée pas de PR** : signature et merge-back sont hors scope (post merge-back).
- Ne coche pas de case `[scope:human]`.
- Timeout implicite 28 min : reste minimal.

## Travail
1. Lis l'ISA et la feature demandée.
2. Complète uniquement ce qui manque pour cette feature.
3. Commit + push sur la branche courante.
4. Écris `/tmp/task_done.md` avec 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`.
