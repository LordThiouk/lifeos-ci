# Forge Rider MS — F4-30 CLOSE-OUT (après timeout finish 46231331487)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip de départ : **`3d91187`** — `wip(e3-forge-rider-ms-f4-30-finish): partial work (agent stopped)`.
Run précédent `46231331487` : tests F4-30* **+76 verts** puis `OC_STATUS=timeout` (silence ~47 min). Carry Serena `178a404` / tip carry `8888a83` **encore valide** (74 critères, steps 1–3 pass) — **pas de carry frais** sauf si tu ajoutes/modifies une claim.

Flutter **3.44.8**. Un job. **Zéro regen goldens. F4-33.1 / F4-32.1 / texte F4-21 intacts.**

## Travail (ordre strict — rapide)

1. `git rev-parse HEAD` doit être `3d91187` ou descendant WIP F4-30. Confirmer ISC-F4-30…30.4 encore `[ ]`.
2. Rejouer **uniquement** les preuves (pas de nouveau code sauf si rouge) :

```bash
export PATH=/tmp/sdk/flutter/bin:$PATH   # ou chemin SDK runner
flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30'
flutter test test/unit/multistop_map_test.dart test/unit/multistop_progression_test.dart
flutter test test/goldens/rider   # 4 rouges préexistants STRICTEMENT identiques ; 0 PNG touché
flutter analyze                   # 0 nouveau
```

Si un golden **carte** diverge : lister PNG + % → **STOP** (planche Papa). Interdit `--update-goldens`.

3. Si tests verts → ISATool **EXACTES** (interdit `ISATool help`) :

```bash
ISA=MEMORY/WORK/20261006-galass-rider-multistop/ISA.md

bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append --isa "$ISA" --section Decisions \
  --text '**2026-11-29 — Forge e3-forge-rider-ms-f4-30-close.** Close-out tip 3d91187 après timeout 46231331487 ; flutter test F4-30* VERT (Flutter 3.44.8) ; ISC-F4-30…30.4 [x] ; aucun golden.'

bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick --isa "$ISA" --claim ISC-F4-30 \
  --evidence "flutter test test/unit/multistop_map_test.dart --name 'ISC-F4-30' VERT tip 3d91187 (Flutter 3.44.8)"
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick --isa "$ISA" --claim ISC-F4-30.1 \
  --evidence "flutter test … ISC-F4-30.1 VERT ; zéro stop_* non courant"
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick --isa "$ISA" --claim ISC-F4-30.2 \
  --evidence "flutter test … bascule markStop/STOP_COMPLETED VERT"
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick --isa "$ISA" --claim ISC-F4-30.3 \
  --evidence "flutter test … dernier arrêt → dest finale VERT"
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick --isa "$ISA" --claim ISC-F4-30.4 \
  --evidence "flutter test … single-stop navigateCurrentLegOnly=false VERT"

bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify --isa "$ISA"
```

4. Commit docs ISA (auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`). Écrire `/tmp/task_done.md` + `.fullrun/e3-forge-rider-ms-f4-30-close_DONE.md` (PASS, tip, ISC [x], preuves). **STOP**.

## Hors scope
Nouveau code produit · regen goldens · Artemis · merge · main · SOS · `ISATool help` · carry Serena · build APK
