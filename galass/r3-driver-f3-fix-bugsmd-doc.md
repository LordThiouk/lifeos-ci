# R3 (Driver) — Lot client F3 : corriger docs/BUGS.md (D-1, D-9, D-12 déjà corrigés, pas obsolètes)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`, feature **F3 · Dispatch / boot**.

## Contexte (verify Forge du 2026-12-02, verdict fail — documentaire uniquement, le code est correct)

Le code et les tests (`flutter test`, PASS) prouvent que D-1, D-9 (run7) et D-12 (run7) sont **corrigés** :
- D-1 : correctif `7176fb64` (27/11) — `lib/core/helper/online_session_policy.dart` absent avant, présent après ; test `test/data/services/foreground_location_boot_test.dart:290` (cas 330, 368) vert.
- D-9 run7 : correctif `e2fbe247` (27/11) — `rememberWindow`/`restoreWindow` (`lib/data/services/dispatch_offer_state.dart:194,209`) ; test `test/presentation/dispatch/offer_countdown_test.dart` ajouté le 30/11 (`295c27ce`) appelle ces méthodes, rouge avant le correctif, vert après.
- D-12 run7 : correctif `883efd81` (27/11) — `dismissIncomingOffer` absent avant ; test `test/presentation/dispatch/single_offer_surface_test.dart:143-163` vert.

Mais `docs/BUGS.md` dit encore **OBSOLÈTE** pour les trois, ce qui est faux.

## À faire (documentaire seulement, aucun correctif de code)

1. `docs/BUGS.md:16-18` : remplacer **OBSOLÈTE** par **CORRIGÉ** pour D-1, D-9 (run7) et D-12 (run7), en citant les correctifs `7176fb64` (D-1), `e2fbe247` (D-9), `883efd81` (D-12) et la preuve rouge→vert déjà consignée dans les Decisions d'ISA du 27/11.
2. `docs/BUGS.md:20` : corriger « 0 corrigé, 3 obsolètes » → « 3 corrigés, 0 obsolète ».
3. `docs/BUGS.md:11` : ré-ancrer « Tests au commit `295c27c` » sur le SHA d'intégration courant (les tests ont évolué après `295c27c`, cf. `b9fe28f5`) — vérifie le SHA HEAD réel de la branche au moment du commit et utilise-le, pas un SHA deviné.
4. `MEMORY/WORK/2026-11-22-galass-driver-lot-client/_ephemeral/EV-lotbugs-20261130/ISC-80.md:36-42`, `ISC-81.md:37-42`, `ISC-82.md:37-42` : retirer « aucun code de production modifié » et le verdict **OBSOLÈTE** (vrai seulement pour les commits de test du 30/11, faux pour le lot complet) ; référencer le correctif et le rouge→vert pour chacun.
5. Si une correction touche un champ de `ISA.md` lui-même (pas seulement `docs/BUGS.md` ou les fichiers `_ephemeral/`), passe par `ISATool.ts` — jamais d'édition à la main de l'ISA. `docs/BUGS.md` et les fichiers `_ephemeral/EV-*` ne sont pas l'ISA et s'éditent normalement.
6. `git diff` : uniquement `docs/BUGS.md` et les 3 fichiers `_ephemeral/EV-lotbugs-20261130/ISC-8{0,1,2}.md`. Rien d'autre ne bouge.
7. Commit clair, **push sur la branche**. **Ne touche pas à main/master. Pas de merge.**

## Anti
Pas de secret affiché. Pas de merge, pas de force-push, pas de reset. Ne régénère aucun golden. Quota/timeout → écris ce qui est fait et ce qui manque dans `/tmp/task_done.md`, `{"status":"fail"}`.

## Après
`/tmp/task_done.md` : SHA HEAD, confirmation des 4 corrections (lignes 11/16-18/20 de BUGS.md + 3 fichiers EV), diff résumé.
