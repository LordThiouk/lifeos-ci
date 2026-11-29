# Task — Intégration Rider MS + lot (`integration/rider-ms-lot-20261129`)

Dépôt **`Galass_Rider`**. Branche **déjà créée** : `integration/rider-ms-lot-20261129` (pointeur initial = `cc65dbc` = `feat/lot-w2-rider`).

**Interdit :** push sur `feat/lot-w2-rider`, `feat/multistop-rider-close-2026-11-20`, `main`. Pas de `--update-goldens`. Pas de regen PNG. Pas de coche ISC. Pas de merge `.fullrun`.

## Travail

1. Confirmer `git rev-parse HEAD` = `cc65dbc5036d567b8ee301af4c8b222bacc54a3d` (ou descendant immédiat de cette intégration).
2. Fusionner **sans ff** :

```bash
git fetch origin feat/multistop-rider-close-2026-11-20
git merge --no-ff 303f02755b6e27e64dec609aa232e02e229fed38 -m "merge: intégration MS (303f027) + lot (cc65dbc)"
```

3. **Résolution de conflits (strict) :**
   - Frise / F4-27 / F4-28 / F4-30 (`navigateCurrentLegOnly`, pin GPS, `driverAnimationListener`), `ride_map_controller`, `poly_line_map`, ride_sheet : **MS gagne**.
   - Fonctions lot (services visibles, tri, lot client) : **lot gagne**.
   - Les 4 PNG : copie **EXACTE** depuis `303f027` (blob) :
     - `test/goldens/rider/course_en_cours_simple.png`
     - `test/goldens/rider/course_terminee.png`
     - `test/goldens/rider/course_en_cours_f427_2_arrets.png`
     - `test/goldens/rider/course_en_cours_f427_3_arrets.png`
     ```bash
     git checkout 303f02755b6e27e64dec609aa232e02e229fed38 -- \
       test/goldens/rider/course_en_cours_simple.png \
       test/goldens/rider/course_terminee.png \
       test/goldens/rider/course_en_cours_f427_2_arrets.png \
       test/goldens/rider/course_en_cours_f427_3_arrets.png
     ```
   - Conflit où les deux côtés changent la **même logique** sans règle ci-dessus : **STOP**, liste fichier + côtés, ne devine pas.
   - Conflits ISA / `fullrun-carry.json` : union sans perdre de cases ; **ne pas** tick ; ne pas recalculer stamp.

4. Preuves (Flutter **3.44.8**) — coller les sorties :

```bash
flutter analyze
flutter test
flutter test test/goldens/rider
```

Critère : **0 failed**, y compris les 4 goldens. Interdit `--update-goldens`.

5. Si VERT : `git status` clean des markers → commit résolution si besoin → **push uniquement** `integration/rider-ms-lot-20261129`. Rapport : SHA tip, N conflits résolus + liste fichiers.
6. Si rouge ou conflit non tranché : **STOP**, pas de force-push, liste fichiers.

## Conflits `merge-tree` connus (lot←MS) — ~13–15 fichiers
`ride_map_controller.dart`, `poly_line_map.dart`, `ride_itinerary_timeline.dart`, `ride_details_*`, `my_strings.dart`, `app_location_controller.dart`, `global_driver_model.dart`, tests `multistop_*`, ISA/carry multistop.
