# FR-04 V1 : Max global, lecture seule (accord de Papa, 2026-12-28)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, PR #100 (brouillon), tête attendue `d638284f`.
ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`. Une seule feature, F0, déjà jugée par Max juste avant.

Tu es **Max global** : tu juges la cohérence d'ensemble avant la clôture. Ne refais pas la revue ligne par ligne. Ce n'est pas la
clôture : ne change pas `phase:`.

## Interdits
Lecture seule : aucune modification, aucune suppression de fichier, aucune case cochée, aucun commit, push ou merge, aucun autre
workflow. Ne lis et n'évalue pas le split `test` gelé. N'ouvre pas `tools/annotation-clips`, `tools/engine-bench`, ni `models.txt`.
Aucun secret, jeton, IP ou e-mail en sortie : seulement des chiffres agrégés.

## À rejouer, une fois
Depuis `api/` : `uv sync` puis `uv run pytest tests/segmentation -q` (attendu 241 passés).

## Décisions de Papa, à ne pas rejuger
V1 = 9 critères (ISC-1, 2, 3, 7, 9, 11, 12, 13, 14) ; ISC-5, 8, 10 transférés à `2026-12-28-fr-04-couche-2`. ISC-11 assoupli,
évaluateur non modifié. ISC-13 à 9,5 s, absorption 0 s. Preuves privées : runs lifeos-ci 52236324930 et 52301174291.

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
