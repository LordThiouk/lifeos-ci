# Vera (ré-audit structure) + re-signature carry étapes 1-3 — Backend lot

Dépôt Galass_backend, branche integration/ms-lot-20261129 (ATTENTION : partagée avec l'ISA Backend MS — ne JAMAIS lire/modifier le dossier ISA de Backend MS ni son carry). ISA cible : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (57/57, phase build).

## Contexte
Le carry de cette ISA a été signé (étapes 1-3) le 2026-11-28 à 11:39 UTC, sans sha enregistré. Depuis, le tick humain ISC-50 (commit `29c232c4`, 2026-12-01T08:55:32Z) a changé le scope signé. Le préflight `--start-step build --chain-phase build` échoue maintenant avec code 2 : « porte vera (proof) ; claims hors périmètre gelé : 1 ». Il faut ré-auditer Vera et re-signer les étapes 1-3 au HEAD actuel AVANT toute tentative de signature de l'étape 4 (build).

## Interdit
Aucun changement de code (app/, tests/). Aucune case cochée/décochée, aucun changement de phase/progress à la main. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`. `bun <ISATool.ts> verify <ISA>` (mismatch de signature → un seul `adopt`, puis re-`verify`).
2. `bun <CheckCompleteness.ts> <ISA> --json` : rapporter le résultat. Si des manques de pure structure apparaissent, corriger uniquement via ISATool.
3. Audit Vera (structure, FullRun.md étape 3) : sections présentes, pas d'ISC orphelin, au moins un Anti, Test Strategy correcte pour chaque ISC du périmètre actuel (57 claims, dont ISC-50 fraîchement coché). Ne touche à aucune claim de fond.
4. Si l'audit est PASS : exporter le carry signé (étapes 1-3) via le préambule CI (`fullrun-carry.json`) au HEAD courant, commit `wip(carry): Vera re-signé steps 1-3 (HEAD <sha>) — backend lot`.
5. Vérification finale obligatoire : relancer `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` et confirmer que le code n'est plus 2 (ou documenter précisément le nouveau code/raison si ce n'est pas le cas).
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats courts. Distingue PROUVÉ (commandes exécutées, sorties lues) vs INTERPRÉTÉ.
