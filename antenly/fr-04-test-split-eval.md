# Évaluation réelle de segmenter.py sur le split test — fr-04-segmentation (PR #100)

`segmenter.py`, `emission.py`, `_bridge.py`, `overlap.py` et 74 tests unitaires (`pytest api/tests/segmentation`) sont déjà sur la branche.
Erreur des runs précédents : les évaluateurs ont été lancés SANS `--predictions` (ils ont donc mesuré la pré-annotation à 58,1 % au lieu de `segmenter.py`), et la prédiction sur les 170 fichiers entiers a dépassé le timeout.

## Actions prioritaires (dans l'ordre)
1. Vérifier que `pytest api/tests/segmentation` passe et que le split de test (36 fichiers audio du corpus HF privé) est téléchargé/disponible.
2. Générer le fichier de prédictions de `segmenter.py` (+ `emission.py` + `overlap.py`) **uniquement sur le split de test (36 fichiers)** — PAS sur les 170 fichiers complets — pour finir largement avant le timeout.
3. Lancer tous les évaluateurs en passant explicitement `--predictions <fichier>` :
   - `uv run python -m antenly_api.eval.segmentation --split=test --predictions <fichier>` (`ISC-2`)
   - `uv run python -m antenly_api.eval.segmentation --per-class --predictions <fichier>` (`ISC-3`)
   - `uv run python -m antenly_api.eval.boundaries --tolerance=2s --predictions <fichier>` (`ISC-5`)
   - `uv run python -m antenly_api.eval.emission_type --predictions <fichier>` (`ISC-6`)
   - `uv run python -m antenly_api.eval.segmentation --overlap-flag --predictions <fichier>` (`ISC-10`)
   - `uv run python -m antenly_api.eval.segmentation --per-class --per-station --predictions <fichier>` (`ISC-11`)
4. Si une métrique de code (`ISC-2`, `5`, `6`, `10`, `11`) échoue par bug ou réglage dans `segmenter.py`/`emission.py`/`overlap.py`, corriger le code (sans ajouter de nouvelle dépendance) et relancer la prédiction sur le split test + les évaluateurs.
5. Cocher via `bun LIFEOS/TOOLS/ISATool.ts` (JAMAIS à la main) uniquement les ISC qui passent réellement avec preuves brutes. Ne jamais fabriquer ni cocher `ISC-4` (aucun label `langue=wo` dans le corpus) ni `ISC-12` si le P95 de relecture reste bloqué côté corpus/annotation. Jamais de `git push` ni `git merge`.