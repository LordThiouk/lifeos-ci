# Build (étape 4, signature carry) — Driver lot (reprise après re-vera)

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` (27/27, phase build). Le carry vient d'être re-signé aux étapes 1-3 au HEAD courant (commit `928401a2`). Il faut maintenant signer l'étape 4 (build) sur cette base fraîche.

## Interdit
Aucun changement de code (lib/, test/). Aucune case cochée/décochée, aucun changement de phase/progress à la main. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`. Confirmer via `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` que la porte build est bien ouverte (codes: aucun, ou au pire un code attendu lié uniquement à l'étape 4 elle-même).
2. Lancer `flutter test` (régression) pour confirmer l'absence de régression sur le HEAD courant.
3. Si vert : exporter le carry signé (étape 4) via le préambule CI (`fullrun-carry.json`), commit `wip(carry): build PASS — carry signé étape 4 (HEAD <sha>) — driver lot`.
4. Vérification finale obligatoire : relancer `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` et confirmer `codes: aucun` avant de conclure PASS. Si bloqué, rapporter l'erreur exacte sans inventer de contournement.
5. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats courts. PROUVÉ vs INTERPRÉTÉ.
