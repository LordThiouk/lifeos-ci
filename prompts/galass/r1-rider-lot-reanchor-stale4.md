# Ré-ancrage buildGuard (preuves périmées) — Rider lot

Dépôt Galass_Rider, branche `integration/rider-ms-lot-20261129` (ATTENTION : partagée avec Rider MS — ne JAMAIS lire/modifier `MEMORY/WORK/20261006-galass-rider-multistop/` ni son carry, même si un commit tiers y touche pendant ce job). ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` (24/24 cochés, phase build/verify).

## Diagnostic confirmé (buildGuard local, lifeos main post-PR#27)
`buildGuard()` au stage verify signale 4 preuves **périmées** (du code a changé depuis l'ancrage `[@sha]`), pas manquantes : **ISC-22.1, ISC-83.1, ISC-83.2, ISC-84.1**. Message exact :
```
preuve périmée (du code a changé depuis) pour ISC-22.1, ISC-83.1, ISC-83.2, ISC-84.1 : rejoue la vérification et re-coche via ISATool tick --evidence
```
ISC-83.2 est un ISC `device` (e2e émulateur) — son journal note déjà qu'aucun émulateur/APK n'est disponible sur la box et que la preuve s'appuie sur les tests unitaires liés (voir journal ISA existant autour du 2026-11-27/28). Ne pas inventer de preuve device : documenter l'état si le test associé n'existe pas.

## Interdit
Aucun changement de code (lib/, test/) sauf si un test casse réellement (auquel cas STOP, ne pas corriger, documenter et arrêter — ce job est un ré-ancrage, pas un correctif). Aucune case décochée. Pas de merge, pas de force-push/reset/revert, pas de branche supprimée, jamais sur `main`. `flutter build`/`flutter run`/gradle interdits — seuls `flutter test`, `flutter analyze`, `dart format` sont permis. Aucun secret/IP affiché. Ne touche à AUCUNE autre ISA que celle-ci (surtout pas Rider MS). Timeout/quota → STOP proprement.

## Étapes
1. `git rev-parse HEAD`.
2. `bun <chemin>/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` : confirmer la liste exacte des ISC périmés sur le HEAD courant (peut différer légèrement si d'autres commits sont arrivés entretemps).
3. Pour chaque ISC listé :
   - ISC-22.1 : `flutter test test/presentation/screens/auth/registration/registration_refresh_test.dart` (+ `profile_complete_prefill_test` si toujours référencé dans l'ISA) ; confirmer vert, SANS modifier de code.
   - ISC-83.1 : `flutter test test/data/controller/select_location_dispose_test.dart`.
   - ISC-83.2 : vérifier si un test nommé existe pour cet ISC (voir journal ISA) ; si oui le rejouer, sinon documenter l'absence de preuve outil rejouable et NE PAS ticker — laisser pour Papa.
   - ISC-84.1 : `flutter test test/data/controller/payment_update_test.dart`.
   - Si vert et code inchangé depuis le dernier tick : re-ancrer via `bun <ISATool.ts> tick --isc <ISC> --evidence "<preuve claire, ≥20 caractères, résultat exact de la commande>"`.
4. `bun <ISATool.ts> verify <ISA>` : doit rester cohérent, 24/24 toujours cochés, aucune régression.
5. Relancer `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` et confirmer `build_guard` vert (ou lister ce qui reste périmé/non ré-ancré, notamment ISC-83.2 si sans preuve rejouable).
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats détaillés, PROUVÉ vs INTERPRÉTÉ, et la sortie complète de l'étape 5.
