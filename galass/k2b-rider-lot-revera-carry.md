# Vera (ré-audit structure) + re-signature carry étapes 1-3 — Rider lot

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129 (partagée avec l'ISA Rider MS — ne JAMAIS lire/modifier `MEMORY/WORK/20261006-galass-rider-multistop/` ni son carry). ISA cible : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` (22/22, phase build).

## Contexte
Le carry de cette ISA a été signé (étapes 1-3) le 2026-11-28 au HEAD `444da6336b`. Depuis, du code/ISA a changé sur la branche partagée (dont un tick `ANTI-W3B` côté Rider lot lui-même, commit `3473054e`). Le préflight `--start-step build --chain-phase build` échoue maintenant avec code 2 : « porte vera (proof) ; claims hors périmètre gelé : 1 » — le scope_fp signé ne correspond plus au scope courant. Il faut ré-auditer Vera et re-signer les étapes 1-3 au HEAD actuel AVANT toute tentative de signature de l'étape 4 (build).

## Interdit
Aucun changement de code (lib/, test/). Aucune case cochée/décochée, aucun changement de phase/progress à la main. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`. `bun <ISATool.ts> verify <ISA>` (mismatch de signature → un seul `adopt`, puis re-`verify`).
2. `bun <CheckCompleteness.ts> <ISA> --json` : rapporter le résultat. Si des manques de pure structure (pas de fond) apparaissent, corriger uniquement via ISATool.
3. Audit Vera (structure, FullRun.md étape 3) : sections présentes, pas d'ISC orphelin, au moins un Anti, Test Strategy correcte pour chaque ISC du périmètre actuel (22 claims + éventuels ajouts comme ANTI-W3B). Ne touche à aucune claim de fond.
4. Si l'audit est PASS : exporter le carry signé (étapes 1-3) via le préambule CI (`fullrun-carry.json`) au HEAD courant, commit `wip(carry): Vera re-signé steps 1-3 (HEAD <sha>) — rider lot`.
5. Vérification finale obligatoire : relancer `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` et confirmer que le code n'est plus 2 (ou documenter précisément le nouveau code/raison si ce n'est pas le cas).
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats courts. Distingue PROUVÉ (commandes exécutées, sorties lues) vs INTERPRÉTÉ.
