# Forge Rider MS — FINIR ISC-F4-21 sur tip wip (Papa 23:19)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`be520ecd`** (`wip(e3-forge-rider-ms-f4-21): partial work`). Carry ancêtre **`f75ee2a`** (Carry16) — **pas de carry frais** (préflight `start_step=build` OK).

**Un seul ISC** : **ISC-F4-21**.

## Travail (ordre strict)

1. Vérifier tip = `be520ecd` (ou descendant wip F4-21). Code déjà poussé : `ride_map_controller`, `ride_details_controller`, `multistop_map_test`, stubs. **Ne pas réécrire le produit** sauf si un test unitaire map échoue pour une cause claire liée à F4-21.
2. Flutter **3.44.8** uniquement :
   - `flutter test test/unit/multistop_map_test.dart`
   - puis régression ciblée : `flutter test test/unit/multistop_*.dart test/unit/dispatch_f3_*.dart`
3. **Coche ISA — commande EXACTE (ne pas lancer `ISATool help` ni lire l’aide)** :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --isc ISC-F4-21 \
  --evidence "flutter test test/unit/multistop_map_test.dart VERT (Flutter 3.44.8) ; tip $(git rev-parse --short HEAD) ; getMarkers ACTIVE/RUNNING : arrêt actif distinct, autres estompés+numérotés"
```

Puis Decisions (même outil, pas d’édition manuelle d’ISA.md) :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --section "Decisions" \
  --text "$(printf '%s\n' "- **$(date -u +%Y-%m-%d\ %H:%M) UTC — Forge finish F4-21** : tests unit map verts Flutter 3.44.8 ; ISC-F4-21 coché ; aucun golden touché.")"
```

4. `ISATool verify` doit rester OK. Commit docs(+fix si besoin) auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. **STOP**.

## Anti-claims

- Pas F4-28 / SOS / `sosSubTitle`. Pas F4-20/26/32/33. **Aucun** `--update-goldens`, **aucun** PNG golden modifié/créé. Pas main. Pas Artemis. Pas merge. Pas de carry Serena. Pas `ISATool help`.

## Goldens

Les 4 écarts pixel préexistants (`course_en_cours_simple` 6,62 %, `course_terminee` 5,92 %, `f427_2_arrets` 4,96 %, `f427_3_arrets` 4,38 %) existent déjà sur `f75ee2a` (mesurés F4-33) — **ne pas les « corriger »**.
