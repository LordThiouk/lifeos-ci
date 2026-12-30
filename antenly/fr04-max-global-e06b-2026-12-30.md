# FR-04 V1 : Max global, lecture seule (accord de Papa, 2026-12-30)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, PR #100 (brouillon), tête attendue `58f725fc` (code, tests et ISA de `e06bf073`).
ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`. Une seule feature, F0, déjà jugée par Max juste avant.

Tu es **Max global** : tu juges la cohérence d'ensemble avant la clôture. Ne refais pas la revue ligne par ligne. Ce n'est pas la
clôture : ne change pas `phase:`.

## Interdits
Lecture seule : aucune modification, aucune suppression de fichier, aucune case cochée, aucun commit, push ou merge, aucun autre
workflow. Ne lis et n'évalue pas le split `test` gelé. N'ouvre pas `tools/annotation-clips`, `tools/engine-bench`, ni `models.txt`.
Aucun secret, jeton, IP ou e-mail en sortie : seulement des chiffres agrégés.

## À rejouer, une fois
Depuis `api/` : `uv sync` puis `uv run pytest tests/segmentation -q` (attendu 325 passés).

## Décisions de Papa, à ne pas rejuger
V1 = 9 critères (ISC-1, 2, 3, 7, 9, 11, 12, 13, 14) ; ISC-5, 8, 10 transférés à `2026-12-28-fr-04-couche-2`. ISC-11 assoupli,
évaluateur non modifié. ISC-13 à 9,5 s, absorption 0 s. Option A (`7c2028fd`) annulée par `212f2b06`. Texte d'ISC-13 remplacé le
30/12 (seuls comptent les pubs et jingles retenus en classe finale par le modèle), cas limite accepté (1 sur 1 120). Preuve privée
d'ISC-13 sur les fichiers d'entraînement : run lifeos-ci 52719917677. 2 blocs de silence à autre et `FROZEN_ALLOWED` acceptés.

Depuis le précédent Max global : toute la chaîne a été rejouée sur `e06bf073` (Vera, Serena, build, verify 52804848235, Max F0
52811051882, tous `pass`). Remarques connues, non bloquantes : ISC-12 cite encore `.md` à un endroit ; mentions « à construire »
périmées en Test Strategy ; dispatch map ancien ; branche sondage d'ISC-14 peu testée.

## Ce que tu dois juger
1. ISA : but, périmètre, critères, anti-critères, décisions et dernières preuves disent-ils la même chose ?
2. ISA, code et doc : mêmes seuils partout ?
3. Carry `fullrun-carry.json` : étapes 1 à 5 `pass`. L'étape 6 n'est pas signée, c'est normal ici.
4. PR entière (`git diff --stat origin/main...HEAD`) : fichier hors sujet, secret, gros binaire, dépendance GPL ?
5. Liste **exacte** (chemin complet) des fichiers de travail présents dans le diff qui devraient être retirés avant `phase: complete`
   et le merge, avec une raison par fichier. Ne supprime rien : le nettoyage attend l'accord de Papa.
6. Un défaut réel interdit-il la clôture ?

## Verdict
Écris `/tmp/task_done.md`. Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis points bloquants, remarques,
fichiers de travail, **PROUVÉ par moi** séparé de **PAS VÉRIFIÉ par moi**. Puis arrête-toi.
