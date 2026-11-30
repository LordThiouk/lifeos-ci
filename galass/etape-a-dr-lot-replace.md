# Étape A — Driver lot : remplacements preuve/statut (PAS de tick)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Règles

- ISATool seulement. **`replace`** (+ `append` Decisions). **Aucun tick**.
- IDs et `progress:` inchangés.
- Commit `chore(isa): étape A assouplissement preuves — driver lot`.

## Avant

`verify` ; progress + liste ID.

## Remplacements

1. **ISC-21, 21.1, 21.2, 21.3, 21.4** : appareil/e2e → « test automatique vert (flutter test) au SHA d'intégration, ou Artemis 46399940585 » (L3a/L3b/L4 ; 21.1 sans L3c).
2. **ISC-80, 81, 82, 82.1 (+ ANTI-W3B)** : « verdict consigné » → « test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert ».
3. **ISC-50 / 50.1** si présents : captures → lecture code + test.
4. **Bridge-1 / Bridge-2 / Bridge-4** si présents : e2e → test API / Artemis.
5. **ISC-22 / ISC-22.1** : « Rider et Driver » / `Rider+Driver` → **Driver** uniquement.
6. **Decisions** append :  
   `Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

verify ; ID/progress inchangés ; commit+push ; rapport.
