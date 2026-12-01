# Ré-ancrage buildGuard (preuves [@sha]) — Rider lot

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129 (ATTENTION : partagée avec Rider MS — ne JAMAIS lire/modifier `MEMORY/WORK/20261006-galass-rider-multistop/` ni son carry, même si un commit tiers y touche pendant ce job). ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` (22/22, phase build).

## Diagnostic confirmé par Papa (FullRunCarry.ts, proveStart, lignes ~528-536)
`buildGuard()` n'est exécuté qu'au stage `verify` (pas au `build-sign`). Il exige que CHAQUE ISC cochée ait une preuve `[@sha]` à jour. Il manque des `[@sha]` sur : **ISC-50 (×2 occurrences), ISC-62, ISC-63, ISC-64, ISC-71, ISC-72, ISC-73** (vérifier aussi les éventuels autres `[@sha]` anciens, antérieurs au dernier commit de code sur la branche).

## Interdit
Aucun changement de code (lib/, test/). Aucune case décochée. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Ne touche à AUCUNE autre ISA que celle-ci (surtout pas Rider MS). Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`.
2. `bun <chemin>/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` : lire la sortie complète, lister précisément chaque ISC bloqué par `buildGuard`.
3. Pour chaque ISC listé (au minimum ISC-50 ×2, ISC-62, ISC-63, ISC-64, ISC-71, ISC-72, ISC-73) :
   - Vérifier que la preuve existante est toujours valide sur le HEAD courant. Rejouer `flutter test` (et `flutter test test/goldens` si pertinent pour l'ISC) ciblé, SANS modifier de code.
   - Re-ancrer via `bun <ISATool.ts> tick --isc <ISC> --evidence "<preuve claire, ≥20 caractères>"`. Pour les deux occurrences ISC-50, vérifier laquelle est `[scope:human]` : ne pas la re-ticker avec un tick normal si elle est signée humaine — documenter son état sans y toucher si incertain.
4. `bun <ISATool.ts> verify <ISA>` : doit rester cohérent.
5. Relancer `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` et confirmer que `buildGuard` est vert. Documenter précisément le résultat.
6. Si le carry étape 4 doit être re-signé après ces ticks, le signaler dans le rapport sans le faire dans ce job.
7. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats détaillés. PROUVÉ vs INTERPRÉTÉ.
