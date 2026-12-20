Mission : DIAGNOSTIC EN LECTURE SEULE du code existant (ne modifie aucun fichier de code ou workflow, ne crée aucune PR ; tu peux uniquement écrire ton rapport final dans `DIAG-VERIFY-GATE-50646087713.md` à la racine de cette branche `diag/verify-gate-50646087713`) pour le double blocage observé sur la porte `verify` dans `LordThiouk/lifeos-ci` lors du run GitHub Actions `50646087713` (`https://github.com/LordThiouk/lifeos-ci/actions/runs/50646087713`).

Symptômes observés sur `50646087713` (14/15 verdicts BLOCK, 1 timeout) :
1. `BLOCK aucune commande de test déclarée (verify-test-cmd absent)` alors que les agents (ex. F0 code-review, F6 Silas) avaient bien affiché `verify-test-cmd: ...` et exécuté les tests.
2. `BLOCK empreinte de feature vide (aucun fichier ni critère trouvé)` avec SHA-256 vide `e3b0c442...`.

Étapes demandées :
1. Cherche dans ce dépôt `lifeos-ci` (avec `rg`, pas `grep`) les endroits exacts qui produisent :
   - `aucune commande de test déclarée` / `verify-test-cmd`
   - `empreinte de feature vide` / `e3b0c442` / calcul d'empreinte par feature en `verify`
2. Inspecte le run `50646087713` via `gh run view 50646087713 -R LordThiouk/lifeos-ci` (si `gh` est disponible ; sinon indique clairement ce qui n'est pas accessible depuis le runner et base l'analyse sur le code source + les workflows du dépôt) :
   - ce que l'agent a réellement émis (`verify-test-cmd`, format, fichiers/logs lus par le parseur) ;
   - pourquoi le parseur `verify-test-cmd` ne l'a pas reconnu (ou dans quel fichier/flux il cherche) ;
   - pourquoi le calcul d'empreinte de feature a trouvé 0 fichier et 0 critère (quel chemin ISA, quel format de section `### F...`, quelle regex, quel `git diff` ou scope de feature).
3. Vérifie aussi les causes possibles du timeout sur le 15e job (`F6 × code-reviewer`).
4. Propose un plan de correctif **100 % générique** (aucun nom de produit, aucun chemin métier, aucune ISC en dur) avec :
   - les fichiers et numéros de lignes exacts à modifier dans `LordThiouk/lifeos-ci` (et vérifie si `LordThiouk/lifeos` est touché ou non) ;
   - les tests unitaires / de non-régression à ajouter pour couvrir chaque cause racine.

Écris ton rapport complet en français (concis, preuves exactes `fichier:ligne`, extraits courts) dans `DIAG-VERIFY-GATE-50646087713.md` et affiche aussi un résumé clair dans ta sortie finale.
