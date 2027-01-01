# Correctif lifeos-ci (suite PR #144) : accepter un chemin partiel trouvé sur une autre branche

## Contexte
Dépôt LordThiouk/lifeos-ci, branche `fix/preuves-autres-branches-2027-01-01` (PR brouillon #144, base `feat/ffmpeg-version-produit`). Le commit a01c0f7 a ajouté à `opencode/verify-mech-checks.sh` la recherche des preuves dans les autres branches du dépôt cible (main/master et verify/*, max/*, build/* exclus). Tests CI « scripts » verts.

Cas réel restant (max global antenly PR #109, run 53088774219, 01/01 04:50 Dakar) : les SHA et le nom de fichier seul sont maintenant retrouvés, mais 1 fichier reste « absent » : l'ISA cite `kaggle-isc78/seq/report.json`, alors que le vrai chemin sur la branche `bench/pr109-v3-results-2026-12-28` est `bench-results/pr109-2026-12-28/remesure-c4f62d07/kaggle-isc78/seq/report.json`. Quand le chemin cité contient un « / », la recherche sur les autres branches n'accepte que le chemin exact.

## À faire
1. Dans `opencode/verify-mech-checks.sh`, recherche sur les autres branches : un chemin cité contenant « / » est accepté s'il correspond EXACTEMENT à la fin d'un chemin de fichier (frontière de dossier : `.../kaggle-isc78/seq/report.json`, jamais `xkaggle-isc78/...`) et si cette correspondance est UNIQUE sur l'ensemble des branches retenues. Note : « résolu sur la branche <nom> : <cité> -> <chemin complet> ». Ambigu (plusieurs correspondances) = FAIL comme aujourd'hui. Mêmes exclusions de branches qu'avant.
2. Ne change pas le comportement sur HEAD (la règle 13b « chemin exact absent -> FAIL (pas de repli basename) » vaut pour HEAD ; vérifie qu'elle passe toujours).
3. Tests dans le fichier de test ajouté par a01c0f7 : chemin partiel unique sur une autre branche = OK ; chemin partiel ambigu entre deux branches = FAIL ; faux suffixe sans frontière de dossier = FAIL ; chemin partiel seulement sur `max/*` = FAIL.

## Règles
- Ne touche pas `models.txt`. Aucun secret affiché. Pas de merge, pas de push sur main, pas de force-push.
- Un commit clair poussé sur `fix/preuves-autres-branches-2027-01-01`. Ne supprime pas les fichiers `_prompt-*.md`.
- Lance le fichier de test concerné et `opencode/tests/verify-mech-checks*` ; colle la sortie brute (OK/KO). Sois rapide : le temps est limité.

## Rapport attendu
Sha du commit, test ajouté, sortie brute des tests.
