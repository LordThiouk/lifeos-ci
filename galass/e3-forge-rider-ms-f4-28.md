# Forge Rider MS — ISC-F4-28 SEUL (Papa 23:39 — après F4-21 coché)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`34e5137`** (ou descendant) avec **ISC-F4-21 `[x]`**. Un job. **Un seul ISC** : **ISC-F4-28**.

## Scope (F4-28 ≠ SOS v1)

F4-28 = panneau existant `RideDetailsSosBottomSheetBody` (pas un nouvel écran) :

1. Traduire `MyStrings.sosSubTitle` → **`« Décris ton urgence »`** (ton app existant).
2. Restaurer / verrouiller le bouton SOS en **`RIDE_ACTIVE`** si absent (déjà en RUNNING depuis `be7462f` ; ACTIVE ajouté historiquement `1a848b0a` — vérifier tip).
3. Test widget ciblé du panneau.
4. **1 nouveau golden uniquement** du panneau SOS sous Flutter **3.44.8**, avec planche comparative **main | branche | diff** pour validation Papa. **Ne pas** régénérer les goldens existants (`--update-goldens` interdit hors ce nouveau fichier).

## Hors scope (SOS v1 — chantier séparé, après réponse Papa)

- Bouton « Appeler la police (17) », message facultatif, support — **ne pas coder**.

## Coche ISA — commande EXACTE (ne pas lancer `ISATool help`)

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --isc ISC-F4-28 \
  --evidence "flutter test <widget SOS> VERT (Flutter 3.44.8) ; sosSubTitle=Décris ton urgence ; golden panneau nouveau + planche main|branche|diff ; tip $(git rev-parse --short HEAD)"
```

Puis `append` Decisions + Verification ; `ISATool verify` OK.

## Anti-claims

Pas F4-21/32/33. Pas SOS v1. Pas `--update-goldens` sur PNG existants. Pas main. Pas Artemis. Pas merge. Pas carry sauf préflight code 2 (alors STOP et rapporter). Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. **STOP**.
