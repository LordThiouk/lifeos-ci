# Forge — signature du build du moteur d'empreintes après correction d'un commentaire (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101, brouillon).
ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`.

## Contexte
Le moteur est déjà construit, mesuré et prouvé : 22 ISC sur 23 cochées (ISC-12 est en phase 2), A1 à A4 cochés. Seul un commentaire a changé depuis la dernière signature (97e955c), binaire identique. Vera et Serena ont
signé le plan actuel. Il manque seulement la signature du build (étape 4). C'est le workflow qui signe, pas toi.

## 1. Garde-fous, sinon arrêt en `fail` sans rien modifier
- `git status --porcelain` est vide.
- `git log -1 --format=%s` commence par `isa(fp-engine): preuves ré-ancrées sur 97e955c`.
- `grep -c '^- \[x\] \*\*ISC' <ISA>` donne 22 ; `grep -cE '^- \[x\] A[1-4] ' <ISA>` donne 4 ; `progress: 22/23`.
- Dans `fullrun-carry.json` (même dossier), les étapes 1, 2 et 3 sont `pass`, `scope_fp` commençant par `1f91e0bfe1a2b725`.
- `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts verify <ISA>` répond `provenance ok`.

## 2. Vérification
Depuis `api/` : `uv sync` puis `uv run pytest ../engine/tests -q -rs`. Attendu : 0 échec. Un ou deux tests peuvent être sautés
(ISC-4 exige 8 cœurs, `strace` peut manquer). Termine par `git status --porcelain`, qui doit rester vide.

## Interdits
- Aucun fichier modifié, créé ou commité : ni code, ni test, ni doc, ni ISA, ni `fullrun-carry.json`.
- Aucune coche ajoutée ou retirée. `phase` reste telle quelle.
- Ne lance ni verify, ni max, ni isa-pipeline. Pas de push, pas de merge, pas de réécriture d'historique.
- Si un test échoue, ne corrige rien : verdict `fail` avec la sortie brute.
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes des points 1 et 2.
