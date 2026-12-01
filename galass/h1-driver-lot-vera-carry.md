# Vera (étape 3, plan seul) + carry signé — Driver lot

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md (phase build). Cette ISA n'a jamais été chaînée Vera/Serena formellement (gérée jusqu'ici par ISATool direct) ; la porte Verify exige maintenant un carry signé valide.

## Interdit
Aucun changement de code (lib/, test/), aucune case cochée/décochée, aucun changement de phase/progress à la main. Pas de push (la porte pousse). Ni main, merge, force-push. Aucun secret. Timeout/quota → STOP.

## Étapes
1. `git rev-parse HEAD`. `bun <ISATool.ts> verify <ISA>` (mismatch → un seul adopt, re-verify).
2. `bun <CheckCompleteness.ts> <ISA> --json` : rapporter. Corriger uniquement des manques de structure via ISATool, jamais le fond des claims.
3. Audit Vera (structure) selon FullRun.md étape 3 : sections présentes, pas d'ISC orphelin, au moins un Anti, colonnes Test Strategy correctes. Note les claims restées ouvertes (Bridge-4 déjà OBSOLÈTE/Bridge-4.1, ISC-50 scope:human) sans y toucher.
4. Si PASS : exporter le carry signé (préambule CI, fullrun-carry.json), commit wip(carry).
5. Rapport /tmp/task_done.md : 1re ligne {"status":"pass"} ou {"status":"fail"}, puis constats. PROUVÉ vs INTERPRÉTÉ.
