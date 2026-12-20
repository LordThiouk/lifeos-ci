# Revue pré-merge en lecture seule : LordThiouk/lifeos-ci PR #116 (HEAD a8abd55f3010e30a04776b1356b59d5c496ca213)

## Règles strictes
- Mode LECTURE SEULE absolu : ne modifier aucun fichier, ne créer aucun commit, ne rien pousser, ne rien poster publiquement sur GitHub (aucun commentaire de PR, aucune review GitHub).
- Écrire le rapport final uniquement dans `task_done.md` en commençant par `APPROVE` ou `REQUEST_CHANGES` (en plus du format attendu par le runner).

## Points obligatoires à vérifier sur `origin/main..HEAD` (`a8abd55f3010e30a04776b1356b59d5c496ca213`)
1. **Correction des 2 points de la revue précédente (`50692134503`)** :
   - **Anti-évasion par lien symbolique** dans `opencode/verify-raw-tests.sh` : la canonicalisation (`cd -P` / `realpath`) couvre-t-elle bien tous les chemins (dossier parent, sous-projet, `pyproject.toml`, `.venv`) et refuse-t-elle fail-closed toute sortie hors de `$dir_real` ? Le test symlink dans `opencode/tests/verify-raw-tests-test.sh` prouve-t-il réellement le blocage ?
   - **Alignement `-C`** dans `opencode/test-cmd-validate.sh` : `-C <path>` et `-C=<path>` sont-ils validés avec la même rigueur que `--directory` / `--project` (refus `..`, chemins absolus, valeur manquante, options non autorisées) ? Les tests ALLOWED/BLOCKED couvrent-ils bien tous ces cas ?
2. **Généricité et sécurité globale** :
   - Aucun nom de produit, aucun nom de dossier métier ni aucune ISC en dur.
   - `env -i` reste étanche (aucune fuite de secrets/variables du runner).
   - Aucun `.venv` ni `uv.lock` créé ou laissé sale dans `$dir`.
3. **Preuves mécaniques** :
   - Lancer `bash opencode/tests/verify-raw-tests-test.sh`, `bash opencode/tests/isa-features-test.sh` et `shellcheck opencode/verify-raw-tests.sh opencode/test-cmd-validate.sh opencode/tests/verify-raw-tests-test.sh` et rapporter les résultats bruts.
4. **Verdict clair** : `APPROVE` si tout est propre, sûr, générique et complet ; sinon `REQUEST_CHANGES` avec liste exacte fichier:ligne des points bloquants.
