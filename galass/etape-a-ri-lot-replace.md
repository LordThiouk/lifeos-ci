# Étape A — Rider lot : remplacements preuve/statut (PAS de tick)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.

## Règles

- ISATool seulement. **`replace`** (+ `append` Decisions). **Aucun tick**.
- IDs et `progress:` inchangés.
- Commit `chore(isa): étape A assouplissement preuves — rider lot`.

## Avant

`verify` ; progress + liste ID.

## Remplacements

1. **ISC-85** : preuve appareil/e2e → « test automatique vert (flutter test) au SHA d'intégration, ou Artemis 46399940585 (L1/L2) ».
2. **ISC-80…84 (+ ANTI-W3B si présent)** : « verdict consigné » → « test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert ».
3. **ISC-50 / 50.1** : captures émulateur → lecture code + test (ne pas cocher).
4. **Bridge-1 / Bridge-2 / Bridge-4** si présents : e2e → test API / Artemis L5.
5. **ISC-22 / ISC-22.1** :  
   - Remplacer « Rider et Driver » → **Driver** dans le texte.  
   - Marquer explicitement **« retiré, décision Papa 30/11 : ISC-22 = Driver seulement »** (cases inchangées — **pas de tick**).
6. **Decisions** append :  
   `Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

verify ; ID/progress inchangés ; commit+push ; rapport.
