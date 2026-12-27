# Forge — signature du build de fr-04 (étape 4), sans aucun changement

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Tête attendue : `b90b1766a37b851ada6bf50640a14faf22067aa2`.

## Contexte
Le code est construit et poussé. Vera et Serena ont signé le plan actuel, et les preuves d'ISC-1, ISC-7 et ISC-9 viennent d'être rejouées.
Il manque seulement la signature du build. C'est le workflow qui signe, pas toi. Aucun travail de build n'est demandé.

## 1. Garde-fous, sinon arrêt en `fail` sans rien modifier
- `git rev-parse HEAD` donne la tête attendue et `git status --porcelain` est vide.
- `grep -c '^- \[x\] \*\*ISC' <ISA>` donne 3 ; `progress: 3/14` ; `phase: build`.
- Dans `fullrun-carry.json` (même dossier), les étapes 1, 2 et 3 sont `pass`, `scope_fp` commençant par `fcec0802c363060b`.
- `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts verify <ISA>` répond `provenance ok`.

## 2. Vérification
Depuis `api/` : `uv sync` puis `uv run pytest tests/segmentation -q -rs`. Attendu : 0 échec.
Termine par `git status --porcelain`, qui doit rester vide.

## Interdits
- Aucun fichier modifié, créé ou commité : ni code, ni test, ni donnée, ni doc, ni ISA, ni `fullrun-carry.json`.
- Aucune coche ajoutée ou retirée, aucune preuve réécrite. `phase` reste telle quelle.
- Aucune mesure ni prédiction sur le split `test`, aucun entraînement, aucun téléchargement d'audio.
- Ne lance ni verify, ni max, ni isa-pipeline. Pas de push, pas de merge, pas de réécriture d'historique.
- Si un test échoue, ne corrige rien : verdict `fail` avec la sortie brute.
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes des points 1 et 2.
