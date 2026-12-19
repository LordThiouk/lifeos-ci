# Mettre à jour flutter-check.yml : ne plus bloquer sur les warnings/infos d'analyze

Dépôt cible : `LordThiouk/galass-ci` (**dépôt PUBLIC**). Branche de travail : `fix/flutter-check-analyze-flags` (créée depuis `main` @ `69de018334a12cfdfb1e05f9708e5ea890b8f9c0`).

## Contexte
Le workflow `.github/workflows/flutter-check.yml` lance `flutter analyze` puis `flutter test` sur `Galass_Rider` / `Galass_Driver` (Flutter `3.44.9`). Lors des runs sur Rider #62 et Driver #30, `flutter analyze` a trouvé 0 erreur mais a terminé en code 1 à cause de warnings/infos préexistants dans le code, donc l'étape `flutter test` a été sautée.

## À faire
1. `git rev-parse HEAD` et `git log -3 --oneline`. Lire `.github/workflows/flutter-check.yml`.
2. Dans `.github/workflows/flutter-check.yml` uniquement, dans l'étape « Flutter analyze », remplacer la commande `flutter analyze` par :
   ```
   flutter analyze --no-fatal-infos --no-fatal-warnings
   ```
   Les erreurs d'analyse doivent continuer à faire échouer l'étape ; les warnings et infos ne doivent plus bloquer `flutter test`. Ne rien changer d'autre (pas d'ajout de `continue-on-error`, pas de changement de version Flutter, des inputs, des permissions ni du token).
3. Valider la syntaxe YAML : `python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' .github/workflows/flutter-check.yml` (ou `actionlint` si disponible). Lancer `bash scripts/test_release_workflows_security.sh` si le script existe, et `gitleaks detect --no-git` (ou équivalent) si gitleaks est disponible. Donner les sorties brutes.
4. Vérifier avec `git diff` que seul `.github/workflows/flutter-check.yml` a changé, et qu'aucun dossier `docs/` n'existe (`git ls-files | grep '^docs/' || echo "pas de docs/"`).
5. Committer sur `fix/flutter-check-analyze-flags` (message clair, ex. `ci: flutter analyze --no-fatal-infos --no-fatal-warnings dans flutter-check`).

## Règles strictes
- **Dépôt PUBLIC** : AUCUN dossier `docs/`, aucune doc sensible, aucun secret, aucun token, aucun fichier de prompt, compte rendu de run ou `task_done.md` dans le dépôt.
- Ne touche aucun autre workflow ni aucun autre fichier.
- Travaille uniquement sur `fix/flutter-check-analyze-flags`. Ne modifie jamais `main`, aucun merge, ne pousse jamais sur `main`.
- Si `task.yml` n'ouvre pas déjà la PR, ouvrir une PR **brouillon** de `fix/flutter-check-analyze-flags` vers `main`. Sinon, ne pas en créer une deuxième.
- Ne déclenche aucun workflow.
- N'invente aucun résultat : cite fichier + ligne, donne les sorties brutes ; si une commande n'a pas pu tourner, dis-le avec la raison.
- Reste sous 28 minutes.

## Livrables
- `.github/workflows/flutter-check.yml` modifié et committé sur `fix/flutter-check-analyze-flags`.
- Rapport dans `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis le diff, les sorties brutes de validation YAML, du test sécurité et de gitleaks, la confirmation qu'aucun `docs/` n'existe, et le SHA du commit.
