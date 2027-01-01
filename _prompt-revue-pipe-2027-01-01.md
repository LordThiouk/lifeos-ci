# Revue du correctif pipeline lifeos-ci (PR #143), en lecture seule

## Contexte
Dépôt LordThiouk/lifeos-ci. Cette branche `review/pipe-correctifs-2027-01-01` = `fix/pipe-correctifs-2027-01-01` (PR #143, tête 7f95da58) + ce fichier prompt. Base de comparaison : `origin/feat/ffmpeg-version-produit` (12ff946). Les 5 commits à relire : de45b57b (signature étape 1 : ne recopier que les étapes 1-3 du carry), 8764d886 (silence_seconds dans task.yml), 1c2ce309 (faux quota « 429 » dans quota.sh et run-fullrun.sh), 830a552f (chien de garde : agent vivant tant qu'un processus enfant actif tourne, plafond = timeout du job), def23e47 (plafond tests bruts réglable `raw_test_timeout_minutes`, défaut 45, un test coupé reste BLOCK). Les correctifs doivent être génériques (tout dépôt produit).

## Ce que tu fais
1. `git fetch origin feat/ffmpeg-version-produit` puis `git diff origin/feat/ffmpeg-version-produit...HEAD` ; relis chaque correctif : exactitude, régressions, cas limites, sécurité (pas de secret, pas d'affaiblissement d'une porte), cohérence des entrées de workflow (bornes, valeurs vides, transmission réelle jusqu'aux scripts).
2. Points à vérifier en particulier :
   - Chien de garde : un processus enfant bloqué ou en sommeil ne doit pas garder l'agent vivant indéfiniment ; le plafond dur s'applique toujours.
   - Tests bruts : un run où 0 commande de test est comptée ne doit JAMAIS être PASS, et doit dire clairement « aucune commande comptée » (défaut observé le 01/01 : porte de 45 min, 0 commande comptée, marquée rouge sans raison claire). Dis si ce cas est bien géré.
   - Quota : un vrai 429 d'API est toujours détecté ; un horodatage ou un numéro contenant 429 ne l'est plus.
   - Signature étape 1 : étapes 1 à 3 recopiées, étape 4 non, message d'erreur exact.
3. Lance les tests du dépôt liés à ces fichiers (`opencode/tests/*.sh`), et la suite complète si le temps le permet ; colle la sortie brute (lignes de fin OK/KO).

## Règles
- LECTURE SEULE : ne modifie aucun fichier, ne pousse aucun correctif. Écris seulement ton rapport.
- Ne touche pas `models.txt`. Aucun secret affiché. Pas de merge, pas de push sur main.

## Rapport attendu
Verdict en première ligne : PASS ou BLOCK. Puis pour chaque correctif : OK ou défaut (fichier:ligne, pourquoi, correctif proposé). Puis la sortie brute des tests. Puis défauts bloquants et non bloquants.
