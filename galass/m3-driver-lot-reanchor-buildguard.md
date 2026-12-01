# Ré-ancrage buildGuard (preuves [@sha]) — Driver lot

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` (27/27, phase build).

## Diagnostic confirmé par Papa (FullRunCarry.ts, proveStart, lignes ~528-536)
`buildGuard()` n'est exécuté qu'au stage `verify` (pas au `build-sign`). Il exige que CHAQUE ISC cochée ait une preuve `[@sha]` à jour. Il manque des `[@sha]` sur : **ISC-50, ISC-20, ISC-60, ISC-66, ISC-67, ISC-68, ISC-69, ISC-70** (vérifier aussi les éventuels autres `[@sha]` anciens, antérieurs au dernier commit de code sur la branche).

## Interdit
Aucun changement de code (lib/, test/). Aucune case décochée. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`.
2. `bun <chemin>/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` : lire la sortie complète, lister précisément chaque ISC bloqué par `buildGuard`.
3. Pour chaque ISC listé (au minimum ISC-50, ISC-20, ISC-60, ISC-66 à ISC-70) :
   - Vérifier que la preuve existante est toujours valide sur le HEAD courant. Rejouer `flutter test` ciblé, SANS modifier de code.
   - Re-ancrer via `bun <ISATool.ts> tick --isc <ISC> --evidence "<preuve claire, ≥20 caractères>"`. Pour ISC-50 (`[scope:human]`, déjà signée par Papa), ne pas la re-ticker avec un tick normal : documenter son état (a-t-elle un `[@sha]` ? sinon, comment la porte humaine ancre-t-elle sa preuve ?) sans y toucher.
4. `bun <ISATool.ts> verify <ISA>` : doit rester cohérent.
5. Relancer `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` et confirmer que `buildGuard` est vert. Documenter précisément le résultat.
6. Si le carry étape 4 doit être re-signé après ces ticks, le signaler dans le rapport sans le faire dans ce job.
7. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats détaillés. PROUVÉ vs INTERPRÉTÉ.
