# Forge Rider MS — F4-30 (Papa 04:40, après Serena)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`8888a83`** (carry Serena `e3-serena-rider-ms-f4-30`, ancré `178a404`, `got:build`, criteriaIds 74).  
Si `FullRunPreflight --start-step build` → code 2 : **STOP** + rapporter (carry périmé — ne pas coder).

Flutter **3.44.8**. Un job. **ISC-F4-33.1 / ISC-F4-32.1 intacts. F4-21 déjà réécrit (sheet) — ne pas retoucher le texte.**

## ISC à implémenter (déjà dans Features F14 — ne pas recréer)

Ordre : 30 → 30.1 → 30.2 → 30.3 ; 30.4 // après 30.1.

- **ISC-F4-30** — RUNNING + ≥1 arrêt ouvert : pin au prochain lieu + polyline **tronçon courant** seul.
- **ISC-F4-30.1** — zéro `stop_*` non courant ; pickup / `driver_marker_id` / `user_marker_id` présents.
- **ISC-F4-30.2** — après `markStopCompleted` / `STOP_COMPLETED` : bascule pin+polyline sans réouvrir l’écran.
- **ISC-F4-30.3** — dernier arrêt fait → destination finale, zéro `stop_*`.
- **ISC-F4-30.4** — sans stops : single-stop inchangé (`navigateCurrentLegOnly == false`).

Texte canonique = ISA Decisions Serena 2026-11-29 04:56 UTC.

## Code (plan Serena — respecter)

1. `ride_map_controller.dart` — `currentLegLatLng`, `navigateCurrentLegOnly` ; `loadMap(..., LatLng? currentLeg)` ; waypoints vides si current-leg ; `getMarkers` saute boucle `stop_*` si current-leg ; `destination_marker_id` = tronçon ; `currentLegTarget(...)` ; `syncCurrentLegFromStops(...)`.
2. `ride_details_controller.dart` — RUNNING + stops → passe `currentLeg` à `loadMap` ; après markStop / STOP_COMPLETED → `syncCurrentLegFromStops`.
3. `poly_line_map.dart` — **aucun** changement de contrat (`myLocationEnabled` false).

Réécrire les 9 tests carte ex-groupe `ISC-F4-21` dans `multistop_map_test.dart` en rouge→vert pour F4-30* (+ progression pour bascule). PENDING garde F4-10.1 numéros.

## Preuves

```bash
flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30'
flutter test test/unit/multistop_map_test.dart test/unit/multistop_progression_test.dart
flutter test test/goldens/rider   # 4 rouges préexistants STRICTEMENT identiques ; 0 PNG touché
flutter analyze                   # 0 nouveau
```

**Interdit `--update-goldens`.** Si un golden carte diverge : lister PNG + % → **STOP** (Papa).

## ISATool — commandes EXACTES (interdit `ISATool help`)

```bash
ISA=/workspace/MEMORY/WORK/20261006-galass-rider-multistop/ISA.md
# adapter chemin si cwd = target/

ISATool append --isa "$ISA" --section Decisions \
  --text '**2026-11-29 — Forge e3-forge-rider-ms-f4-30.** Code current-leg + tests unit Flutter 3.44.8 ; ISC-F4-30…30.4 [x] ; aucun golden ; F4-33.1/32.1 intacts.'

ISATool tick --isa "$ISA" --claim ISC-F4-30 \
  --evidence "flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30' VERT (Flutter 3.44.8)"
ISATool tick --isa "$ISA" --claim ISC-F4-30.1 \
  --evidence "flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30.1' VERT ; zéro stop_* non courant"
ISATool tick --isa "$ISA" --claim ISC-F4-30.2 \
  --evidence "flutter test … progression + map — bascule après markStop/STOP_COMPLETED VERT"
ISATool tick --isa "$ISA" --claim ISC-F4-30.3 \
  --evidence "flutter test … dernier arrêt → destination finale, zéro stop_* VERT"
ISATool tick --isa "$ISA" --claim ISC-F4-30.4 \
  --evidence "flutter test … single-stop navigateCurrentLegOnly=false VERT"

ISATool verify --isa "$ISA"
```

Auteur commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. `/tmp/task_done.md` + DONE. **STOP** (close-out = job suivant si criteriaIds/scope changent → carry Serena d’abord).

## Interdit

Regen goldens · toucher F4-21 texte · F4-33.1/32.1 · Artemis · merge · main · SOS · `ISATool help` · carry Serena · build APK box
