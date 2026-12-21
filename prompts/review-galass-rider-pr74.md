# Revue de code pré-merge — Galass_Rider PR #74 (`fix/rider-autocomplete-gps-bias`)

Tu es le relecteur de code indépendant (code-review + sécurité + qualité) avant fusion de la PR #74 (`main...fix/rider-autocomplete-gps-bias`).
NE MODIFIE PAS le code applicatif. Fais une vraie revue factuelle sur preuves d'outil :

1. Lire `git diff main...HEAD` en entier et vérifier :
   - Le verrou `components=country:...` est bien retiré de `searchAddressByLocationName`.
   - Le biais géographique (`location` + `radius`, sans `strictbounds`) utilise `position` quand valide et tombe proprement sur Dakar/Sénégal quand `position == null` ou `(0.0, 0.0)`.
   - Aucun autre verrou `country:sn` oublié dans le flux recherche d'adresse course Rider.
   - Présence des 3 obligations PR hors ISA : ligne `CHANGELOG.md`, mise à jour `docs/CODEMAPS/`, tests ciblés verrouillant la règle.
   - Aucun fichier parasite (prompt, rapport temporaire, secret).
2. Exécuter `flutter analyze` et `flutter test test/data/repo/location_search_repo_test.dart` (et vérifier les résultats exacts).
3. Rendre un verdict clair **APPROVE** ou **REQUEST_CHANGES** avec les preuves exactes (fichiers, lignes, sorties de commandes) dans ta réponse finale. Ne pousse aucun fichier inutile sur la branche.