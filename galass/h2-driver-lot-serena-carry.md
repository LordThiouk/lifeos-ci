# Serena (étape 4, plan seul) + carry signé — Driver lot

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md. Vera vient de passer (carry exporté).
But : passe d'architecture (étape 4) pour rendre la porte franchissable jusqu'à Verify. Aucun code à construire : tout est déjà écrit. Le plan doit le constater.

## Interdit
Aucun changement de code, aucune case cochée/décochée, pas de changement de phase/progress à la main. Pas de push. Ni main, merge, force-push. Aucun secret. Timeout/quota → STOP.

## Étapes
1. `git rev-parse HEAD` ; `bun <ISATool.ts> verify <ISA>` (mismatch → un seul adopt, re-verify).
2. Écrire dans l'ISA (ISATool append, section Decisions) un plan court : critères déjà `[x]` listés par groupe avec `ui|code` et exécuteur ; les 2 points restants (Bridge-4 OBSOLÈTE/Bridge-4.1 déjà traités ; ISC-50 scope:human) nommés tels quels, rien à construire dessus.
3. Exporter le carry signé (préambule CI), commit wip(carry).
4. Rapport /tmp/task_done.md : 1re ligne {"status":"pass"} ou {"status":"fail"}. PROUVÉ vs INTERPRÉTÉ.
