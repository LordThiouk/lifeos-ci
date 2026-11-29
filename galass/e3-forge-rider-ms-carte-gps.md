# Forge Rider MS — pin GPS live + fix removeListener (Papa 01:18, après Serena)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`9f7484f`** (plan+carry Serena `e3-serena-rider-ms-carte-gps`). Carry tip OK `start_step=build` — **pas de carry frais** sauf préflight code 2 (STOP + rapporter).

Flutter **3.44.8**. Un job. **F4-30 interdit. F4-21 intact.**

## ISC (créer enfants stables puis coder)

Via ISATool (pas d’édition manuelle, **pas de `ISATool help`**) créer puis implémenter :

- **ISC-F4-33.1** — pin client `user_marker_id` suit le GPS en direct ; abonnement arrêté à la fermeture.
- **ISC-F4-32.1** — `_animateMarker` retire le listener par la **même référence** que `addListener` ; plus de `removeListener(() {})`.

Texte canonique = décision Serena 2026-11-29 02:15 UTC dans ISA Decisions.

## Code (plan Serena — respecter)

1. `app_location_controller.dart` — `startLiveTracking` / `stopLiveTracking` via `Geolocator.getPositionStream` ; `positionUpdates` broadcast ; `emitPositionForTest` ; `onClose` cleanup.
2. `ride_map_controller.dart` — `startUserLocationTracking` / `stopUserLocationTracking` branché sur `positionUpdates` → `updateUserLocation` ; fix `_animateMarker` : champ `_driverAnimationListener`, `removeListener` par référence (plus jamais `removeListener(() {})`).
3. `poly_line_map.dart` — `initState` : start live + tracking ; `dispose` : stop ; `myLocationEnabled` reste `false`.

## Preuves

- Rouge→vert unit (Flutter 3.44.8) : déplacement pin sur 2 positions test ; stop = plus de move ; listener identité ; `removeListener(() {})` absent du source.
- `flutter test test/unit/multistop_map_test.dart` (+ nouveau fichier si besoin) VERT.
- **Aucun** `--update-goldens`. Aucun PNG touché (surtout SOS / 4 frise).
- ISATool tick ISC-F4-33.1 + ISC-F4-32.1 avec evidence. Append Decisions. `verify` OK.
- Commit auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. `/tmp/task_done.md` + DONE. **STOP**.

## Interdit

F4-30 · modifier F4-21 · regen goldens · Artemis · merge · main · SOS v1 · carry Serena
