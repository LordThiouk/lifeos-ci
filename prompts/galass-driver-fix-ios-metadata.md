# Tâche : corriger l'erreur Fastlane `upload_to_app_store` (`./fastlane/metadata/ios`) sur `Galass_Driver`

## Contexte prouvé
Le run iOS `release` `50675943993` sur `Galass_Driver v1.2.4+65` a réussi jusqu'à `shorebird release ios` (IPA 55.1 MB uploadé), puis a échoué à la dernière étape `upload_to_app_store(deliver_opts)` (`ios/fastlane/Fastfile` ligne 517) avec :
```
[!] Unsupported directory name(s) for screenshots/metadata in './fastlane/metadata': ios
Valid directory names are: ["ar-SA", ..., "en-US", ..., "fr-FR", ..., "default"]
Enable 'ignore_language_directory_validation' to prevent this validation from happening
```

## Objectif
1. Inspecter `ios/fastlane/Fastfile` (autour de `deliver_opts` / `lane :release` / `upload_to_app_store`) et l'arborescence de `ios/fastlane/metadata/` dans `Galass_Driver`.
2. Corriger proprement la cause racine pour que `upload_to_app_store` n'échoue plus sur `./fastlane/metadata/ios` :
   - Si les métadonnées iOS sont sous `ios/fastlane/metadata/ios/<locale>` (ex. `fr-FR`, `en-US`), passer le bon `metadata_path` dans `deliver_opts` (ex. `metadata_path: "./fastlane/metadata/ios"`), OU si `skip_metadata: true` / pas de métadonnées locales à pousser, s'assurer que `deliver_opts` pointe vers le bon dossier valide (ou active `ignore_language_directory_validation: true` uniquement si nécessaire en plus du bon `metadata_path`). Choisir la solution la plus propre au vu du contenu réel de `ios/fastlane/metadata/` et de la logique existante dans `ios/fastlane/Fastfile` (notamment `set_asc_whats_new!`).
   - Ne PAS supprimer de fichiers de métadonnées existants sans certitude ; privilégier le bon `metadata_path` dans `deliver_opts` si `ios/fastlane/metadata/ios` contient les locales.
3. Règle obligatoire hors ISA (3 éléments) :
   - Ajouter une ligne dans `CHANGELOG.md` (section `[Unreleased]` ou en tête) expliquant quoi et pourquoi (correctif `metadata_path` / validation metadata Fastlane iOS `upload_to_app_store`).
   - Mettre à jour `docs/CODEMAPS/` si un fichier codemap documente le flux release Fastlane iOS (vérifier s'il existe ; sinon le noter dans `/tmp/task_done.md`).
   - Ajouter au moins un test ciblé (script ou test existant sur `Fastfile`) qui verrouille que `deliver_opts` / `upload_to_app_store` gère correctement le dossier `fastlane/metadata/ios` (ne tombe plus sur le dossier parent contenant `ios`).
4. Vérifications avant commit :
   - `ruby -c ios/fastlane/Fastfile` (syntaxe Ruby valide).
   - Lancer le test ciblé ajouté (doit passer à 0).
   - `git status --short` propre, aucun secret, aucun fichier temporaire commité.
5. Commiter sur `fix/ios-fastlane-metadata-path` avec un message clair (`fix(ios): fix Fastlane metadata path for upload_to_app_store`), puis pousser la branche.
6. Écrire `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}` avec le résumé court et les commandes vérifiées.