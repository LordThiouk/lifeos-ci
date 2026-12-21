# Revue pré-merge (lecture seule) — Correctif Galass

## Consigne stricte
Tu effectues une **revue de code pré-merge en lecture seule** sur la branche courante par rapport à `origin/main`.
- **NE MODIFIE AUCUN FICHIER** du dépôt et **NE FAIS AUCUN COMMIT**.
- Inspecte `git log --oneline origin/main..HEAD`, `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`.

## Points à vérifier (sur preuves réelles uniquement)
1. **Périmètre & propreté** : aucun fichier parasite (prompts, logs, comptes rendus, secrets, clés en dur, code concurrent), diff minimal et cohérent.
2. **Qualité & robustesse du code** : pas de bug logique, pas de fuite mémoire / null-safety cassée, gestion d'erreur propre, conventions du dépôt respectées.
3. **Sécurité** : aucune fuite de secret/PII, aucun risque introduit.
4. **Exigences hors-ISA** :
   - ligne présente dans `CHANGELOG.md` ;
   - `docs/CODEMAPS/` mis à jour si une règle métier / un flux documenté change ;
   - au moins un test ciblé présent et pertinent.
5. **Preuves Flutter** : exécuter `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 erreur) et lancer les tests ciblés modifiés/ajoutés dans la PR (tous verts).

## Sortie attendue (`task_done.md`)
- Si tout est conforme : `{"status":"pass"}` en première ligne, suivi de `VERDICT: PASS`, des preuves exactes (`git diff --stat`, `flutter analyze`, tests ciblés) et d'éventuelles remarques mineures non bloquantes.
- Si un point bloquant existe (bug, erreur analyze, test ciblé en échec, secret, fichier parasite) : `{"status":"fail"}` en première ligne, suivi de `VERDICT: BLOCK` et de la liste précise (fichier:ligne + correction attendue).