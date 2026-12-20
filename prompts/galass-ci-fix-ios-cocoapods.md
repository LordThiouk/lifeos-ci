# Tâche : Corriger CocoaPods cassé dans `release-ios` (et `patch-ios` si concerné) sur `galass-ci`

## Contexte et erreur prouvée
Lors des runs `store-release.yml` du 20/12/2026 (`50670313742` Rider `v1.1.4` et `50670317464` Driver `v1.2.4+65`), Fastlane Match réussit, puis `bundle exec fastlane ios release` lance `flutter build ios --config-only --release ...`, qui échoue sur les deux apps avec :
```
Warning: CocoaPods is installed but broken. Skipping pod install.
You appear to have CocoaPods installed but it is not working.
This can happen if the version of Ruby that CocoaPods was installed with is different from the one being used to invoke it.
CocoaPods not installed or not in valid state.
```

## Double cause technique sur `macos-latest`
1. `ruby/setup-ruby@v1` (Ruby 3.3) met Ruby 3.3 en tête du `PATH`, alors que le `pod` préinstallé sur `macos-latest` appartient à un autre Ruby et que `cocoapods` n'est pas installé dans Ruby 3.3.
2. En plus, `flutter build ios` est lancé depuis `bundle exec fastlane` : Bundler exporte `RUBYOPT`, `BUNDLE_GEMFILE`, `BUNDLE_BIN_PATH`, `BUNDLER_SETUP` dans l'environnement des sous-processus. Un binaire `pod` basé sur Ruby qui hérite de `RUBYOPT=-rbundler/setup` échoue si `cocoapods` n'est pas dans le `Gemfile` de l'app.

## Objectifs
1. **Dans `.github/workflows/store-release.yml` (job `release-ios`)** — et dans `.github/workflows/shorebird-patch.yml` (`patch-ios`) s'il utilise `ruby/setup-ruby` ou `pod` sur macOS :
   - Ajouter une étape juste après `Setup Ruby` (ex. `Ensure CocoaPods works with Ruby 3.3 and Bundler`) qui :
     - installe `cocoapods` dans le Ruby 3.3 actif (`gem install cocoapods --no-document`) si absent ;
     - résout le chemin réel du binaire `pod` (`REAL_POD="$(gem which cocoapods >/dev/null && command -v pod)"` ou `$(ruby -e 'puts File.join(Gem.bindir, "pod")')`) ;
     - crée un wrapper propre dans `$RUNNER_TEMP/cocoapods-bin/pod` (`chmod +x`) qui fait `unset RUBYOPT BUNDLE_GEMFILE BUNDLE_BIN_PATH BUNDLER_SETUP BUNDLER_VERSION` puis `exec "$REAL_POD" "$@"` ;
     - ajoute `$RUNNER_TEMP/cocoapods-bin` en tête de `$GITHUB_PATH` ;
     - vérifie immédiatement que `pod --version` passe (et qu'un appel avec `RUBYOPT` propre fonctionne).
   - Ne PAS toucher aux autres règles de sécurité (`persist-credentials: false`, `permissions`, `environment`, `flutter-version: latest`, `allow_diffs`, interdiction de `3.44.9`, absence de `GIT_CONFIG_KEY_0=http.https://github.com/.extraheader` avec `MATCH_GIT_BASIC_AUTHORIZATION`, etc.).
2. **Mettre à jour `scripts/test_release_workflows_security.sh`** :
   - Ajouter une vérification ciblée garantissant que `release-ios` installe/vérifie CocoaPods (`cocoapods` et `pod --version`) et nettoie l'environnement Bundler pour `pod`.
   - Garder toutes les règles existantes (dont l'interdiction absolue de tout dossier `docs/`).
3. **Règles absolues du dépôt public `LordThiouk/galass-ci`** :
   - **AUCUN dossier `docs/`** dans ce dépôt.
   - **Aucun secret** en dur.
   - Exclure `.git` des recherches (`rg --glob '!.git'`), arrêter après 2 passes vides.

## Vérifications obligatoires avant commit
- Valider le YAML de tous les workflows (`python3 -c 'import yaml; ...'` si PyYAML dispo).
- Lancer `bash -n scripts/test_release_workflows_security.sh`.
- Lancer `bash scripts/test_release_workflows_security.sh` et vérifier code retour 0.
- Commit propre sur la branche `fix/ios-cocoapods-ruby` (jamais sur `main`).

## Sortie attendue (`/tmp/task_done.md`)
Première ligne : `{"status":"pass"}` (ou `{"status":"fail"}`), suivi d'un court résumé factuel des fichiers modifiés et des commandes exécutées avec leurs codes de retour.
