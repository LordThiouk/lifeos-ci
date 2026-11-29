# Forge Rider MS — FINIR ISC-F4-28 sur tip wip (Papa 00:21)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`8506ad63`** (`wip(e3-forge-rider-ms-f4-28): partial work`). Carry ancêtre OK pour `start_step=build` — **pas de carry frais** sauf préflight code 2 (alors STOP et rapporter).

**Un seul ISC** : **ISC-F4-28**.

## Travail (ordre strict)

1. Vérifier tip = `8506ad63` (ou descendant wip F4-28). Code déjà poussé : `sosSubTitle` → « Décris ton urgence », SOS `RIDE_ACTIVE`, golden `test/goldens/rider/rider_sos_panneau.png`, tests widget/golden. **Ne pas réécrire le produit** sauf test rouge clair lié à F4-28.
2. Flutter **3.44.8** uniquement :
   - `flutter test test/widget/sos_panel_test.dart`
   - `flutter test test/goldens/rider/rider_sos_sheet_golden_test.dart`
   - Les 4 goldens frise préexistants (6,62 / 5,92 / 4,96 / 4,38 %) **ne doivent pas bloquer** — ne pas les toucher.
3. **Planche** main | branche | diff du panneau SOS (`rider_sos_panneau`) — republier sous `.fullrun/f4-28-sos_boards/` (et laisser le workflow la remonter). **Aucun** `--update-goldens` sur PNG existants ; le golden SOS déjà créé ne doit **pas** être régénéré sauf si le test golden échoue pour cause de harness cassé (alors STOP et rapporter).
4. **Coche ISA — commande EXACTE (ne pas lancer `ISATool help` ni lire l’aide)** :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --isc ISC-F4-28 \
  --evidence "flutter test test/widget/sos_panel_test.dart + rider_sos_sheet_golden_test VERT (Flutter 3.44.8) ; sosSubTitle=Décris ton urgence ; SOS RIDE_ACTIVE ; golden rider_sos_panneau + planche main|branche|diff ; tip $(git rev-parse --short HEAD)"
```

Puis Decisions (même outil, pas d’édition manuelle d’ISA.md) :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --section "Decisions" \
  --text "$(printf '%s\n' "- **$(date -u +%Y-%m-%d\ %H:%M) UTC — Forge finish F4-28** : widget+golden panneau VERT Flutter 3.44.8 ; ISC-F4-28 coché ; planche main|branche|diff ; aucun autre golden touché.")"
```

5. `ISATool verify` doit rester OK. Commit docs(+fix si besoin) auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. **STOP**.

## Hors scope

- **SOS v1** (bouton « Appeler la police (17) », texte validé Papa « Ton alerte est envoyée à l'équipe Galass… ») — **ne pas coder**.
- Pas F4-21/30/32/33. Pas regen des 4 goldens frise. Pas main. Pas Artemis. Pas merge. Pas carry Serena. Pas `ISATool help`.

## Anti-claims

Un job. Un ISC. Timeout précédent = `OC_STATUS=timeout` — terminer coche + planche seulement.
