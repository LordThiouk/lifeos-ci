# F3 (Rider MS) — étape Vera seule + carry signé (Papa 01/12 00:26)

Dépôt `Galass_Rider`, branche `integration/rider-ms-lot-20261129`. ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` (phase climbing, 48/48, 74 `[x]`, 0 `[ ]`).
But : la porte FullRun refuse de démarrer à Verify (« porte vera (proof) ») faute de preuve signée valide. Rejouer Vera pour obtenir le PASS et exporter le carry signé, SANS rien changer d'autre.

## Interdit
Aucun changement de code (`lib/`, `test/`, goldens). Aucune case cochée/décochée, aucun changement de `phase`, d'ID de claim, de `progress` à la main. Pas de push (la porte pousse). Ni `main`, merge, force-push. Aucun secret/adresse serveur. Timeout/quota → STOP.

## Étapes
1. `git rev-parse HEAD`. `bun <ISATool.ts> verify <ISA>` (si `provenance-mismatch` : un seul `adopt`, re-verify).
2. `bun <CheckCompleteness.ts> <ISA> --json` : rapporter. Corriger uniquement des manques de STRUCTURE (sections, orphelins, colonnes Test Strategy) via ISATool, jamais le fond des claims.
3. Audit Vera (structure) selon `FullRun.md` étape 3 : sections présentes, pas d'ISC orphelin, au moins un Anti, colonnes Test Strategy correctes.
4. Si PASS : exporter le carry signé comme décrit dans le préambule CI (`fullrun-carry.json`), commit `wip(carry)`.
5. Rapport `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats. PROUVÉ vs INTERPRÉTÉ.
