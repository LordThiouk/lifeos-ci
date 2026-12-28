# Serena — re-signature du plan de fr-04 (deux couches, 2026-12-28)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Tête attendue : `9cdb2b80b44475c76bea74592c2d32ee370c1407`. Vera a signé le plan actuel.

## Contexte
Le 2026-12-28, Papa a transféré ISC-5, ISC-8 et ISC-10 à `2026-12-28-fr-04-couche-2` et assoupli ISC-11. La V1 garde 9 critères, tous
cochés avec preuve.

## Ta mission : Serena seule (relecture du plan, aucune édition)
1. Garde-fous, sinon arrêt en `fail` : tête attendue, dépôt propre, étapes 1 et 2 `pass` dans `fullrun-carry.json`.
2. Relis le plan de l'ISA (faisabilité, dispatch map) face aux 9 critères, à `api/src/antenly_api/segmentation/` et
   `api/src/antenly_api/eval/` : le plan reste-t-il valable, et que manque-t-il avant `verify` ?
3. Plan réellement incohérent avec les critères : verdict `fail`, et dis ce qui manque. Sinon `pass`, remarques comprises.

## Interdits
- Aucune édition de `ISA.md`, aucune coche, aucun fichier modifié, créé ou commité dans le dépôt.
- Ne lis pas et n'évalue pas le split `test` ; aucune mesure, aucun entraînement, aucun téléchargement d'audio.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les constats.
