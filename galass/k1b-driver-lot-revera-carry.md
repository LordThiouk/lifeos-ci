# Vera (ré-audit structure) + re-signature carry étapes 1-3 — Driver lot

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129 (ATTENTION : partagée avec l'ISA Driver MS si elle existe — ne JAMAIS lire/modifier un autre dossier ISA que celui ci-dessous ni son carry). ISA cible : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` (27/27, phase build).

## Contexte (diagnostic confirmé par Papa)
Le carry a été signé aux étapes 1-3 par le commit `5d2682f32` au SHA `bc40a5d3`, AVANT le commit `961852a0b` (human-tick ISC-50, 2026-12-01). Ce commit a modifié la ligne ISC-50 dans l'ISA → le scope gelé (`criteriaIds`/`scope_fp`) ne correspond plus au scope courant. Le build-sign (`52b11dc2e`) a signé l'étape 4 sur la base de ces étapes 1-3 encore périmées, d'où l'échec du préflight `verify` : « porte build (proof) ; claims hors périmètre gelé : 1 ; codes : 2(,3) ». Il faut ré-auditer Vera et re-signer les étapes 1-3 au HEAD actuel (qui inclut déjà ISC-50 et le carry étape 4 du build-sign précédent) AVANT de re-signer l'étape 4.

## Interdit
Aucun changement de code (lib/, test/). Aucune case cochée/décochée, aucun changement de phase/progress à la main. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`. `bun <ISATool.ts> verify <ISA>` (mismatch de signature → un seul `adopt`, puis re-`verify`).
2. `bun <CheckCompleteness.ts> <ISA> --json` : rapporter le résultat. Si des manques de pure structure apparaissent, corriger uniquement via ISATool.
3. Audit Vera (structure, FullRun.md étape 3) : sections présentes, pas d'ISC orphelin, au moins un Anti, Test Strategy correcte pour les 27 claims actuelles (dont ISC-50 déjà coché). Ne touche à aucune claim de fond.
4. Si l'audit est PASS : exporter le carry signé (étapes 1-3) via le préambule CI (`fullrun-carry.json`) au HEAD courant, commit `wip(carry): Vera re-signé steps 1-3 (HEAD <sha>) — driver lot`.
5. Vérification finale obligatoire : relancer `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` et confirmer que le code n'est plus 2 (ou documenter précisément le nouveau code/raison si ce n'est pas le cas).
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats courts. Distingue PROUVÉ (commandes exécutées, sorties lues) vs INTERPRÉTÉ.
