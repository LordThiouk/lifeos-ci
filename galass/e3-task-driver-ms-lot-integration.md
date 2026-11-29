# Task — Intégration Driver MS + lot (`integration/driver-ms-lot-20261129`)

Dépôt **`Galass_Driver`**. Branche **déjà créée** : `integration/driver-ms-lot-20261129` (pointeur initial = `42a298f` = `feat/lot-w2-driver`).

MS Driver confirmé : branche **`feat/multistop-e2e-2026-11-15`** tip **`a8264c93a5c83c96d65a0353a0e1605ba68001a9`** (`a8264c9`).

**Interdit :** push sur `feat/lot-w2-driver`, `feat/multistop-e2e-2026-11-15`, `main`. Pas de `--update-goldens`. Pas de coche ISC. Pas de merge `.fullrun`.

## Travail

1. Confirmer `git rev-parse HEAD` = `42a298f…` (tip lot).
2. Fusionner **sans ff** :

```bash
git fetch origin feat/multistop-e2e-2026-11-15
git merge --no-ff a8264c93a5c83c96d65a0353a0e1605ba68001a9 -m "merge: intégration MS Driver (a8264c9) + lot (42a298f)"
```

3. **Résolution :**
   - Arrêts / frise / ride_details / complete-stop / timeline / tests stops : **MS gagne**.
   - Fonctions lot (inscription image obligatoire, services visibles, tri) : **lot gagne**.
   - ISA et `fullrun-carry.json` : union sans perdre de cases ; **sans cocher** ; sans recalculer stamp.
   - Même logique modifiée des deux côtés, sans règle ci-dessus : **STOP**, liste fichier + versions, ne devine pas.

4. Preuves Flutter **3.44.8** — coller sorties :

```bash
flutter analyze
flutter test
# goldens s'il y en a :
flutter test test/goldens 2>/dev/null || true
```

Critère : **0 failed**. Interdit `--update-goldens`.

5. VERT → push **uniquement** `integration/driver-ms-lot-20261129` ; rapport SHA + N conflits + liste.
6. ROUGE / conflit non tranché → **STOP**, pas de force-push.

## Conflits `merge-tree` connus (indicatif)
`test/unit/multistop_itinerary_progress_test.dart`, `test/unit/multistop_stops_progress_test.dart`, `test/goldens/driver/README.md` (+ éventuels auto-merges ride_details / timeline).
