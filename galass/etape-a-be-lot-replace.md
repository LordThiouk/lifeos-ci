# Étape A — Backend lot : remplacements preuve/statut (PAS de tick)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Règles

- ISATool seulement (`bun LIFEOS/TOOLS/ISATool.ts`). Stamp = clé CI existante.
- **`replace`** (+ `append` Decisions). **Aucun tick/untick/human-tick**.
- IDs et `progress:` inchangés. Ambigu → ne pas toucher, lister.
- Pas main/merge/force-push/reset/revert. Pas de secret/host staging.
- Commit `chore(isa): étape A assouplissement preuves — backend lot`.

## Avant

`verify` ; noter progress + liste ID.

## Remplacements

1. **ISC-21, 21.1, 21.2, 21.3, 21.4** (claims + table) : « capture appareil / logcat / e2e » → preuve assouplie : « test automatique vert (flutter test / PHPUnit) au SHA d'intégration, ou run Artemis lot 46399940585 » (21.1 : sans L3c ; 21.4 : PHPUnit upload JPEG).
2. **ISC-85** : idem (Artemis L1/L2 46399940585 + flutter test).
3. **ISC-80…84 (+ ANTI-W3B si présent)** : « verdict consigné / REPRODUIT » → « test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert ».
4. **ISC-50 / 50.1** : « captures émulateur avant » → « lecture du code + test automatique » (50.1 reste ouvert si pas de correctif — ne pas cocher).
5. **Bridge-1, Bridge-2, Bridge-4** : « capture e2e » → « test API backend (+ L5 Artemis 46399940585 pour Bridge-4 si cité) ».
6. **ISC-22 / ISC-22.1** (LOT seulement) : remplacer « Rider et Driver » / `Rider+Driver` / `Rider|Driver` par **Driver** dans le texte. **Ne pas** toucher d'ISC-22 MS rollback.
7. **Decisions** append :  
   `Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

verify ; ID/progress inchangés ; commit+push ; rapport SHA + ambiguës.
