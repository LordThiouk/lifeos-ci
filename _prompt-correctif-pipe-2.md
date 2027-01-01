# Correctif pipeline lifeos-ci, passe 2 (PR #143) : tout corriger en une fois

## Contexte
Dépôt LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (PR brouillon #143, base `feat/ffmpeg-version-produit` 12ff946). La passe 1 a poussé 5 correctifs : de45b57b (signature étape 1 : étapes 1-3 seulement), 8764d886 (silence_seconds dans task.yml), 1c2ce309 (faux quota 429), 830a552f (chien de garde et processus enfant actif), def23e47 (plafond tests bruts réglable `raw_test_timeout_minutes`, défaut 45). Sur la base, le job CI « scripts » passe ; sur cette branche, il échoue (run 53068335531). Les correctifs doivent rester génériques, pour tout dépôt produit.

## À corriger, tout dans cette passe
1. **Tests rouges introduits par la passe 1** (job scripts, « Tests shell » et « Tests opencode ») :
   - `opencode/tests/critical-state-isolation-test.sh` : échoue avec un message qui se termine par « …V encore utilisé pour un état de sécurité ». Un des nouveaux correctifs lit probablement une variable d'environnement pour un état de sécurité, alors que la règle impose de passer par un fichier ou par $TOOLS_DIR. Corrige le code, pas le test.
   - `opencode/tests/critical-git-isolation-test.sh` : même famille (« …V encore utilisé »). Corrige le code.
   - `opencode/tests/public-output-test.sh` : échoue (sortie publique des journaux). Trouve quel correctif a changé la sortie publique et rends-la conforme.
   - « test non listé dans run-all.sh : task-silence-input-test.sh » : ajoute ce nouveau test, et tout autre test ajouté par la passe 1, dans `opencode/tests/run-all.sh`.
2. **Porte des tests bruts qui ne compte rien** : le 01/01 sur antenly #105 (F2, forge-audit), le contrôle a tourné 45 min, a compté 0 commande, 0 réussite, 0 échec, puis a marqué les tests en rouge sans raison claire. Attendu : 0 commande comptée = BLOCK avec la raison explicite « aucune commande de test comptée » (jamais PASS), et la cause est journalisée (commande non extraite, sortie vide, coupure…). Ajoute un test.
3. **Signatures verify parallèles qui se marchent dessus** : le 01/01 sur antenly #109 (isa-pipeline, verify), les signatures de 3 groupes (jobs `isa-verify / sign (…)`) ont poussé en même temps sur la même branche ; une seule est passée, les 2 autres ont été refusées (« rejected … fetch first »), et le run a fini en erreur sans passer au max. Attendu : sérialiser ces signatures (concurrency GitHub par dépôt et branche, sans annuler celles qui attendent) ET/OU refaire fetch + rebase + nouvel essai, borné à 3 tentatives, en fast-forward seulement (jamais de force-push). Ajoute un test.

## Règles
- Ne touche pas `models.txt` ni la liste des modèles. Aucun secret affiché. Pas de merge, pas de push sur main, pas de force-push.
- Un commit par point, poussé sur `fix/pipe-correctifs-2027-01-01`.
- À la fin, lance `bash opencode/tests/run-all.sh` (ou la suite équivalente du job scripts) et colle la sortie brute : nombre de tests OK et KO. Objectif : 0 KO.
- Ne supprime pas les fichiers prompt `_prompt-*.md` : ils seront supprimés avant le merge.

## Rapport attendu
Pour chaque point : fichiers modifiés, sha du commit, test ajouté, sortie brute. Puis ce qui n'a pas pu être fait et pourquoi.
