# Correctif générique lifeos-ci : chercher les preuves aussi dans les autres branches du dépôt cible

## Contexte
Dépôt LordThiouk/lifeos-ci, branche `fix/preuves-autres-branches-2027-01-01` (depuis `feat/ffmpeg-version-produit`, 12ff946). Décision de Papa (01/01/2027, 02:47 Dakar) : le contrôle mécanique des preuves doit trouver une preuve publiée sur une autre branche du MÊME dépôt cible (par exemple une branche de mesures `bench/...`), au lieu de la déclarer absente. Correctif générique, valable pour tout dépôt produit.

Cas réel : le max global de antenly PR #109 (run 53075765695, 01/01 02:44) a été refusé par `opencode/verify-mech-checks.sh` avant le modèle : 2 fichiers « absents » (`kaggle-isc78/seq/report.json`, `merge_v2_batch.py`) et 17 « SHA non ancrés ». Tous existent sur la branche `bench/pr109-v3-results-2026-12-28` du même dépôt, hors historique de la PR. Aujourd'hui le script ne cherche que dans HEAD (lignes ~400-440), les PR fusionnées (`merged_pr_of`) et les dépôts annexes (`extra_find_path`, `extra_anchor_sha`).

## À faire
1. Dans `opencode/verify-mech-checks.sh` : après HEAD et les PR fusionnées, et avant de déclarer « absent » ou « non ancré » :
   - SHA cité : accepté s'il est l'ancêtre d'au moins une branche distante du dépôt cible (`git branch -r --contains` après un fetch des refs `refs/heads/*`). Note : « SHA <sha> ancré sur la branche <nom> ».
   - Chemin cité (chemin complet ou nom de fichier seul) : cherché dans l'arbre des branches distantes ; accepté seulement si la correspondance est unique (même règle d'ambiguïté que pour HEAD). Note : « résolu sur la branche <nom> : <chemin> ».
   - Le fetch doit être borné (timeout), sans identifiants affichés, et ne jamais modifier la branche de travail ni HEAD. Si le fetch échoue, le comportement actuel reste inchangé (fail-closed).
   - Garde-fous : exclure `main`/`master`, exclure les branches de verdict produites par le pipeline (`verify/*`, `max/*`, `build/*`), pour qu'un verdict ne serve jamais de preuve. Un fichier absent de partout et un SHA inconnu restent des FAIL.
2. Vérifie que les workflows qui appellent ce script (verify, max par feature, max global) laissent au checkout accès aux refs distantes (fetch-depth ou fetch explicite), sinon ajoute ce qu'il faut.
3. Tests dans `opencode/tests/` (et inscris-les dans `opencode/tests/run-all.sh`) : preuve sur une autre branche = OK ; SHA sur une autre branche = OK ; fichier ambigu entre deux branches = FAIL ; preuve seulement sur `verify/*` ou `max/*` = FAIL ; fetch impossible = FAIL comme avant. Les tests existants (dont 14a, 15b, 17b, 19b, 21b) doivent toujours passer.

## Règles
- Ne touche pas `models.txt`. Aucun secret affiché. Pas de merge, pas de push sur main, pas de force-push.
- Un ou deux commits clairs, poussés sur `fix/preuves-autres-branches-2027-01-01`. Ne supprime pas ce fichier prompt.
- À la fin, lance `bash opencode/tests/run-all.sh` et colle la sortie brute (OK/KO). Objectif : 0 KO.

## Rapport attendu
Fichiers modifiés, sha des commits, tests ajoutés, sortie brute des tests, et ce qui n'a pas pu être fait.
