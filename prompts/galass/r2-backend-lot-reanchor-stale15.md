# Ré-ancrage buildGuard (15 preuves périmées) — Backend lot

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`. ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (66/66 cochés, phase build/verify).

## Périmètre complet (15 ISC — confirmé par Papa le 2026-12-01)
`buildGuard()` signale 15 ISC périmés au total :
`ISC-20.1`, `ISC-20.2`, `ISC-21.1`, `ISC-21.2`, `ISC-21.3`, `ISC-21.4`, `ISC-22.1`, `ISC-23.1`, `ISC-30.2`, `ISC-80.1`, `ISC-81.1`, `ISC-82.1`, `ISC-83.1`, `ISC-83.2`, `ISC-84.1`.

Note : `ISC-21.1` à `ISC-21.4` (caméra Driver dans cet ISA lot) sont **distincts** de `ISC-21` (mise en prod) de l'ISA Backend MS. Papa a confirmé qu'il faut les **inclure** dans ce ré-ancrage. Ne touche à AUCUNE autre ISA (en particulier jamais à l'ISA Backend MS).

## Interdit
Aucun changement de code (`app/`, `routes/`, `tests/`, `lib/`, `test/`) sauf si un test casse réellement (dans ce cas STOP, ne pas corriger, documenter, arrêter — ré-ancrage uniquement). Aucune case décochée. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée, jamais sur `main`. `flutter build`/`flutter run`/gradle interdits — seuls `php artisan test`, `phpunit`, `flutter test`, `git`, `ISATool.ts`, `FullRunPreflight.ts` permis. Aucun secret/IP affiché. Ne touche pas à `ISC-50` (`[scope:human]`). Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`.
2. `bun <chemin>/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --start-step verify --chain-phase verify --details` : confirmer la liste exacte des ISC périmés sur le HEAD courant.
3. Pour chacun des 15 ISC périmés :
   - **ISC côté Backend (`ISC-20.2`, `ISC-30.2`, et tout autre test PHP/Laravel présent dans `Galass_backend`)** : rejouer la commande `php artisan test` / `phpunit` correspondante sur le HEAD courant.
   - **ISC enfants côté Rider / Driver (`ISC-20.1`, `ISC-21.1..21.4`, `ISC-22.1`, `ISC-23.1`, `ISC-80.1`, `ISC-81.1`, `ISC-82.1`, `ISC-83.1`, `ISC-83.2`, `ISC-84.1`)** : lire dans la section `## Verification` / `## Decisions` de `ISA.md` la preuve déjà établie (et vérifier dans les dépôts enfants `../Galass_Rider` ou `../Galass_Driver` si montés via `extra_repos`, ou rejouer le test Flutter correspondant s'il est présent). Si la preuve est vérifiée verte et qu'aucun code correspondant n'a cassé, ré-ancrer via `bun <ISATool.ts> tick --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --isc <ISC> --evidence "<preuve exacte, ≥20 car., commande + résultat>"`. Si un critère n'a réellement aucune preuve vérifiable, ne pas inventer : documenter et s'arrêter.
4. `bun <ISATool.ts> verify MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` : doit retourner `✅ provenance ok`, 66/66 cochés.
5. Relancer `FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --start-step verify --chain-phase verify --details` et vérifier que `build_guard` passe à 0 stale / 0 unanchored (porte `verify` prête).
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats PROUVÉ vs INTERPRÉTÉ et sortie complète de l'étape 5.
