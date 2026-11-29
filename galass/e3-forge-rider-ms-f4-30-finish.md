# Forge Rider MS — F4-30 CONTINUE (après timeout 46227125599)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip de départ : **`927e9c4`** — `wip(e3-forge-rider-ms-f4-30): partial work (agent stopped)`.
Run précédent `46227125599` : `OC_STATUS=timeout` (quota deepseek → mimo, plafond). Carry Serena `8888a83` / head `178a404` **encore valide** — **pas de carry frais**.

Flutter **3.44.8**. Un job. **ISC-F4-33.1 / ISC-F4-32.1 intacts. Ne pas retoucher le texte F4-21.**

## État WIP (reprendre, ne pas jeter)

Fichiers déjà touchés au tip `927e9c4` :
- `lib/data/controller/map/ride_map_controller.dart`
- `lib/data/controller/ride/ride_details/ride_details_controller.dart`
- tests unit divers (`dispatch_f3_*`, `multistop_pusher`, `cash_payment_exit`)

**Compléter** current-leg F4-30* + tests `multistop_map_test` / `multistop_progression_test` (rouge→vert), puis ticks.

## ISC (Features F14 — déjà créés, ne pas recréer)

Ordre : 30 → 30.1 → 30.2 → 30.3 ; 30.4 // après 30.1.

- **ISC-F4-30** — RUNNING + ≥1 arrêt ouvert : pin prochain lieu + polyline tronçon courant.
- **ISC-F4-30.1** — zéro `stop_*` non courant ; pickup / driver / user markers OK.
- **ISC-F4-30.2** — après markStop / STOP_COMPLETED : bascule sans réouvrir.
- **ISC-F4-30.3** — dernier arrêt → destination finale, zéro `stop_*`.
- **ISC-F4-30.4** — sans stops : `navigateCurrentLegOnly == false`.

## Preuves

```bash
flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30'
flutter test test/unit/multistop_map_test.dart test/unit/multistop_progression_test.dart
flutter test test/goldens/rider   # 4 rouges préexistants STRICTEMENT identiques ; 0 PNG touché
flutter analyze                   # 0 nouveau
```

**Interdit `--update-goldens`.** Si golden carte diverge : lister + STOP (Papa).

## ISATool — EXACTES (interdit `ISATool help`)

```bash
ISA=/workspace/MEMORY/WORK/20261006-galass-rider-multistop/ISA.md

ISATool append --isa "$ISA" --section Decisions \
  --text '**2026-11-29 — Forge e3-forge-rider-ms-f4-30-finish.** Continue tip 927e9c4 après timeout 46227125599 ; current-leg + tests Flutter 3.44.8 ; ISC-F4-30…30.4 [x] ; aucun golden.'

ISATool tick --isa "$ISA" --claim ISC-F4-30 \
  --evidence "flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30' VERT (Flutter 3.44.8)"
ISATool tick --isa "$ISA" --claim ISC-F4-30.1 \
  --evidence "flutter test … ISC-F4-30.1 VERT ; zéro stop_* non courant"
ISATool tick --isa "$ISA" --claim ISC-F4-30.2 \
  --evidence "flutter test … bascule markStop/STOP_COMPLETED VERT"
ISATool tick --isa "$ISA" --claim ISC-F4-30.3 \
  --evidence "flutter test … dernier arrêt → dest finale VERT"
ISATool tick --isa "$ISA" --claim ISC-F4-30.4 \
  --evidence "flutter test … single-stop navigateCurrentLegOnly=false VERT"

ISATool verify --isa "$ISA"
```

Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. `/tmp/task_done.md` + `.fullrun/e3-forge-rider-ms-f4-30-finish_DONE.md`. **STOP**.

## Interdit

Regen goldens · texte F4-21 · F4-33.1/32.1 · Artemis · merge · main · SOS · `ISATool help` · carry Serena · build APK box · jeter le WIP
