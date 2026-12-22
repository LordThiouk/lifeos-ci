# FR-04 Segmentation — Option A validée par Papa (2026-12-22 14:34 Dakar)

## Décision produit validée par Papa (à enregistrer dans ISA.md via ISATool.ts uniquement)
- **Garder le socle `ina` existant sur CPU** (`inaSpeechSegmenter` + `scripts/corpus/preannot/` déjà branché dans `api/src/antenly_api/segmentation/segmenter.py`, commit `990efcb2`).
- **Améliorations Phase 1 (CPU, reproductibles, sans fuite de données)** :
  1. **Fusion / lissage des frontières (`ISC-5`)** : éliminer la sur-segmentation actuelle (12 709 frontières prédites vs 30 annotées, F1 = 0,0028) par fusion cohérente des segments adjacents de même classe / filtrage post-traitement calibré uniquement sur le split train.
  2. **Classifieur supervisé léger entraîné uniquement sur le split train** (graine `20261102`, zéro lecture des labels du split test à l'entraînement) sur features audio/ina pour améliorer :
     - `ISC-2` : exactitude globale sur le split test ;
     - `ISC-3` : rappel par classe sur les 3 classes mesurables en phase 1 (`parole`, `musique`, `pub`) ;
     - `ISC-10` : drapeau de superposition `musique+parole` (rappel ≥ 85 %, 0 chant étiqueté parole sans drapeau) ;
     - `ISC-11` : erreur par classe et écart par station.
- **Critères explicitement reportés en Phase 2 par Papa (ne PAS bloquer Phase 1 dessus, ne PAS fabriquer de mesures)** :
  - `ISC-4` (parole wolof : 0 segment `langue=wo` dans le corpus actuel) → Phase 2.
  - `ISC-6` (type d'émission : absent du PRD, 15,5 % actuel) → Phase 2.
  - `ISC-12` (P95 humain déjà figé à 666 ms dans le corpus relu) → Phase 2.
  - Classe `jingle` dans `ISC-3` (seulement 4 échantillons en test ; garder la classe dans le schéma `ISC-1`, mais reporter l'exigence de rappel 85 % sur `jingle` en Phase 2).

## Règles strictes
- Toute édition de `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` passe OBLIGATOIREMENT par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Ne jamais cocher une ISC dont la mesure réelle sur le split test échoue au seuil ; toujours exécuter les évaluateurs réels avec `--predictions` et consigner les chiffres exacts.
- Aucun code concurrent, aucun secret affiché, aucune modification de `main`.
