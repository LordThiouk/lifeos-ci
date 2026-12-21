# Revue de code pré-merge — Galass_Rider PR #74 (`fix/rider-autocomplete-gps-bias`)

Tu es le relecteur de code indépendant (code-review + sécurité + qualité) avant fusion de la PR #74 (`main...HEAD`).
NE MODIFIE PAS les fichiers du dépôt (`lib/`, `test/`, `CHANGELOG.md`, `docs/`). Fais une vraie revue factuelle et rapide :

1. Lire `git diff main...HEAD` en entier et vérifier :
   - Le verrou `components=country:...` est bien retiré de `searchAddressByLocationName`.
   - Le biais géographique (`location` + `radius`, sans `strictbounds`) utilise `position` quand valide et bascule proprement sur Dakar/Sénégal quand `position == null` ou `(0.0, 0.0)`.
   - Aucun autre verrou `country:sn` oublié dans le flux de recherche d'adresse course Rider.
   - Présence des 3 obligations PR hors ISA : ligne `CHANGELOG.md`, mise à jour `docs/CODEMAPS/`, tests ciblés.
   - Aucun fichier parasite (prompt, rapport temporaire, secret).
2. Exécuter `flutter analyze` et `flutter test test/data/repo/location_search_repo_test.dart` et noter les sorties exactes.
3. **OBLIGATOIRE POUR TERMINER PROPREMENT** : écrire le fichier `task_done.md` à la racine du dépôt avec :
   - Ligne 1 exactement : `{"status":"pass"}` si APPROVE, ou `{"status":"fail"}` si REQUEST_CHANGES.
   - Ensuite le rapport complet de revue (verdict, points vérifiés, preuves exactes `flutter analyze` et `flutter test`, éventuels problèmes trouvés).
4. Ne fais AUCUN `git commit` ni `git push` (la lecture de `task_done.md` par le harnais suffit). Termine immédiatement après avoir écrit `task_done.md`.