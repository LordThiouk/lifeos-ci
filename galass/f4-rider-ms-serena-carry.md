# F4 (Rider MS) — étape Serena seule + carry signé (Papa 01/12 00:29)

Dépôt `Galass_Rider`, branche `integration/rider-ms-lot-20261129`. ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` (phase climbing, 48/48, 74 `[x]`, 0 `[ ]`). Vera vient de passer (carry exporté).
But : passe d'architecture (FullRun étape 4) pour rendre la porte franchissable jusqu'à Build/Verify. Aucune case n'est ouverte : le plan doit le constater et lister, par claim, `ui|code` et l'exécuteur, sans rien rebuilder.

## Interdit
Aucun changement de code, aucune case cochée/décochée, pas de changement de `phase`/`progress` à la main. Pas de push (la porte pousse). Ni `main`, merge, force-push. Aucun secret/adresse serveur. Timeout/quota → STOP.

## Étapes
1. `git rev-parse HEAD` ; `bun <ISATool.ts> verify <ISA>` (mismatch → un seul `adopt`, re-verify).
2. Écrire dans l'ISA (via ISATool `append`, section Decisions/Plan) un plan court : 0 claim à construire ; les 74 claims déjà `[x]` listés par groupe avec `ui|code` ; les points device/e2e restants nommés tels quels (ne rien inventer).
3. Exporter le carry signé (préambule CI), commit `wip(carry)`.
4. Rapport `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`. PROUVÉ vs INTERPRÉTÉ.
