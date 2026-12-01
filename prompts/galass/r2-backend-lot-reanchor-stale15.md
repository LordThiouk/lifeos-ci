# Ré-ancrage buildGuard (preuves périmées) — Backend lot

Dépôt Galass_backend, branche `integration/ms-lot-20261129`. ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (66/66 cochés, phase build/verify).

## ATTENTION — périmètre volontairement réduit (décision Papa)
`buildGuard()` signale 15 ISC périmés au total : ISC-20.1, ISC-20.2, **ISC-21.1, ISC-21.2, ISC-21.3, ISC-21.4**, ISC-22.1, ISC-23.1, ISC-30.2, ISC-80.1, ISC-81.1, ISC-82.1, ISC-83.1, ISC-83.2, ISC-84.1.

**Papa a explicitement demandé de ne jamais toucher à "ISC-21 Backend MS".** Ce lot a son propre ISC-21 (caméra Driver, historique HOLD le 2026-11-28 : "ticker seulement si le tip Driver contient ImageSource.camera") — il n'est pas certain qu'il s'agisse du même ISC-21 que celui visé par la consigne, ou d'un ISC-21 distinct dans une autre ISA ("Backend MS"). Par précaution : **ce job NE TOUCHE PAS à ISC-21.1, ISC-21.2, ISC-21.3, ISC-21.4** — les laisser tels quels, ne pas rejouer leurs tests, ne pas les re-ticker, même s'ils restent listés périmés après ce job. Documenter leur état sans y toucher.

**Périmètre réel de ce job (11 ISC) :** ISC-20.1, ISC-20.2, ISC-22.1, ISC-23.1, ISC-30.2, ISC-80.1, ISC-81.1, ISC-82.1, ISC-83.1, ISC-83.2, ISC-84.1.

## Interdit
Aucun changement de code (lib/, test/, app/) sauf si un test casse réellement (STOP, ne pas corriger, documenter, arrêter — ré-ancrage uniquement). Aucune case décochée. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée, jamais sur `main`. `flutter build`/`flutter run`/gradle interdits — seuls `flutter test`, `flutter analyze`, `dart format`, `php artisan test`, `phpunit` permis. Aucun secret/IP affiché. Ne touche à AUCUNE autre ISA que celle-ci. **Ne touche pas à ISC-21.1 à ISC-21.4** (voir ci-dessus). Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`.
2. `bun <chemin>/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` : confirmer la liste exacte des ISC périmés sur le HEAD courant.
3. Pour chacun des 11 ISC du périmètre réel (jamais ISC-21.x) :
   - ISC-20.1 : `flutter test test/presentation/auth/registration_photo_test.dart`
   - ISC-20.2 : `php artisan test --filter=DriverLegacyLoginTest`
   - ISC-22.1 : identifier le test nommé après ISC-22 dans le journal ISA, le rejouer
   - ISC-23.1 : `flutter test test/presentation/permissions/always_location_denied_test.dart`
   - ISC-30.2 : `php artisan test --filter=Payment`
   - ISC-80.1 : `flutter test test/data/services/foreground_location_boot_test.dart`
   - ISC-81.1 : `flutter test test/presentation/dispatch/offer_countdown_test.dart`
   - ISC-82.1 : `flutter test test/presentation/dispatch/single_offer_surface_test.dart`
   - ISC-83.1 : `flutter test test/data/controller/select_location_dispose_test.dart`
   - ISC-83.2 : ISC `device` (e2e) — vérifier si un test nommé rejouable existe (voir journal ISA) ; si oui le rejouer, sinon documenter l'absence de preuve outil rejouable et NE PAS ticker.
   - ISC-84.1 : `flutter test test/data/controller/payment_update_test.dart`
   - Si vert et code inchangé depuis le dernier tick : re-ancrer via `bun <ISATool.ts> tick --isc <ISC> --evidence "<preuve claire, ≥20 caractères, résultat exact de la commande>"`.
4. `bun <ISATool.ts> verify <ISA>` : doit rester cohérent, 66/66 toujours cochés, aucune régression.
5. Relancer `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` et confirmer `build_guard` vert pour le périmètre réel (ISC-21.x resteront probablement listés périmés — c'est attendu, ne pas essayer de les faire disparaître).
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats détaillés, PROUVÉ vs INTERPRÉTÉ, sortie complète de l'étape 5, et confirmation explicite qu'ISC-21.1 à ISC-21.4 n'ont pas été touchés.
