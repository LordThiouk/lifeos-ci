# Ré-ancrage buildGuard (preuves [@sha]) — Backend lot

Dépôt Galass_backend, branche integration/ms-lot-20261129 (partagée avec Backend MS — ne JAMAIS toucher à son dossier ISA ni à son carry). ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (57/57, phase build).

## Diagnostic confirmé par Papa (FullRunCarry.ts, proveStart, lignes ~528-536)
`buildGuard()` n'est exécuté qu'au stage `verify` (pas au `build-sign`). Il exige que CHAQUE ISC cochée ait une preuve `[@sha]` à jour (pas de sha du tout, ou sha antérieur au dernier commit de code touchant son périmètre) dès que l'ISA a déjà au moins une preuve ancrée. Il manque des `[@sha]` sur : **ISC-30, ISC-50** (vérifier aussi les éventuels autres `[@sha]` anciens, antérieurs au dernier commit de code sur la branche). C'est ce qui fait redescendre `verify` à `build (proof)` avec code 2, APRÈS que le build-sign ait signé l'étape 4 avec succès.

## Interdit
Aucun changement de code (app/, tests/). Aucune case décochée. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée. Aucun secret/IP affiché. Ne touche à AUCUNE autre ISA que celle-ci. Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`.
2. `bun <chemin>/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` : lire la sortie complète, lister précisément chaque ISC bloqué par `buildGuard` (sans `[@sha]` ou `[@sha]` périmé) — ne pas se fier uniquement à la liste de Papa ci-dessus, vérifier ce que l'outil rapporte réellement maintenant.
3. Pour chaque ISC listé par le préflight (au minimum ISC-30, ISC-50) :
   - Vérifier que la preuve existante (tests/artefacts déjà en place, sans aucun changement de code) est toujours valide sur le HEAD courant. Rejouer la commande de vérification pertinente si besoin (ex: `php artisan test` ciblé) SANS modifier de code.
   - Re-ancrer la ligne via `bun <ISATool.ts> tick --isc <ISC> --evidence "<preuve claire, ≥20 caractères, reflétant l'état réel sur ce HEAD>"` (ou la syntaxe équivalente qui réécrit la preuve avec le sha courant — vérifier l'aide `ISATool.ts --help` si besoin). Si ISC-50 est en `[scope:human]`, ne PAS la re-ticker via `tick` normal : vérifier comment sa ligne porte déjà un `[@sha]` (humaine, signée) — si elle n'en a pas, demander conseil avant d'inventer un contournement du human-tick existant.
4. `bun <ISATool.ts> verify <ISA>` : doit rester cohérent (pas de mismatch de signature).
5. Relancer `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` et confirmer que `buildGuard` est vert (plus de code 2 lié au build proof). Documenter précisément le résultat, y compris si un blocage persiste.
6. Si le carry étape 4 doit être re-signé après ces ticks (scope_fp a changé), le signaler clairement dans le rapport sans le faire soi-même dans ce job (laisser le job build-sign suivant s'en charger).
7. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats détaillés (ISC traités, preuves, résultat du préflight final). PROUVÉ vs INTERPRÉTÉ.
