# Tâche : corriger le wrapper `pod` dans `galass-ci` pour `bundle exec fastlane` (GEM_HOME / GEM_PATH / RUBYLIB)

## Contexte prouvé
Les runs iOS `50672509696` (Rider) et `50672513099` (Driver) après la PR #36 ont encore échoué sur :
`Warning: CocoaPods is installed but broken. Skipping pod install.`
`CocoaPods not installed or not in valid state.`
pendant `flutter build ios --config-only` appelé par `bundle exec fastlane`.

Cause : le wrapper `$RUNNER_TEMP/cocoapods-bin/pod` nettoie `RUBYOPT` et `BUNDLE_*`, mais pas `GEM_HOME`, `GEM_PATH` ni `RUBYLIB`. Or `bundle exec` modifie `GEM_HOME`, `GEM_PATH`, `RUBYLIB` et `PATH` pour les restreindre aux gems du bundle Fastlane (qui ne contient pas `cocoapods`), ce qui fait échouer `pod --version` lancé depuis `bundle exec fastlane`.

## Objectif
Dans `.github/workflows/store-release.yml` (job `release-ios`) :
1. Dans l'étape `Ensure CocoaPods works with Ruby 3.3 and Bundler` :
   - Capturer après installation de `cocoapods` le chemin réel de Ruby 3.3 (`RUBY_BINDIR="$(ruby -e 'puts RbConfig::CONFIG["bindir"]')"`, `CLEAN_GEM_HOME="$(ruby -e 'puts Gem.dir')"`, `CLEAN_GEM_PATH="$(ruby -e 'puts Gem.path.join(File::PATH_SEPARATOR)')"`, et `REAL_POD`).
   - Dans le wrapper `$COCOAPODS_BIN/pod` :
     - Nettoyer : `unset RUBYOPT RUBYLIB GEM_HOME GEM_PATH BUNDLE_GEMFILE BUNDLE_BIN_PATH BUNDLER_SETUP BUNDLER_VERSION BUNDLE_PATH BUNDLE_ORIG_PATH BUNDLE_ORIG_GEM_PATH BUNDLE_ORIG_MANPATH || true`
     - Restaurer explicitement :
       `export GEM_HOME="<CLEAN_GEM_HOME>"`
       `export GEM_PATH="<CLEAN_GEM_PATH>"`
       `export PATH="<RUBY_BINDIR>:$PATH"`
     - Exécuter `exec "<REAL_POD>" "$@"`.
   - Vérifier que le wrapper fonctionne même avec `GEM_PATH`, `GEM_HOME`, `RUBYLIB` et `RUBYOPT` pollués :
     `env RUBYOPT=-rbundler/setup RUBYLIB=/nonexistent GEM_HOME=/nonexistent GEM_PATH=/nonexistent pod --version`
2. Dans l'étape `Run Fastlane iOS release` (juste après `bundle install` et avant `bundle exec fastlane`) :
   - S'assurer que `$RUNNER_TEMP/cocoapods-bin` est bien en tête de `PATH` et lancer `bundle exec sh -c 'which pod && pod --version'` pour prouver immédiatement que `pod` fonctionne dans l'environnement réel de `bundle exec` avant de lancer Fastlane.
3. Vérifier si un autre workflow iOS du dépôt (ex. `shorebird-patch.yml` si existant) a le même appel `bundle exec fastlane` / `pod` ; si oui, appliquer la même correction minimale, sinon ne pas y toucher.
4. Mettre à jour `scripts/test_release_workflows_security.sh` pour vérifier :
   - que le wrapper `pod` nettoie `RUBYLIB`, `GEM_HOME` et `GEM_PATH` (et restaure `GEM_HOME`/`GEM_PATH`),
   - que `bundle exec` vérifie `pod --version` avant `bundle exec fastlane`.

## Contraintes absolues
- Dépôt PUBLIC `LordThiouk/galass-ci` : **AUCUN dossier `docs/`**, aucun secret, aucun fichier temporaire commité.
- Vérifications obligatoires avant commit :
  1. `bash scripts/test_release_workflows_security.sh` (doit passer à 0).
  2. Validation syntaxe YAML de `.github/workflows/store-release.yml` (via `python3 -c 'import yaml; yaml.safe_load(open(".github/workflows/store-release.yml"))'`).
  3. `git status --short` propre (uniquement les fichiers voulus).
- Commiter sur `fix/ios-cocoapods-bundler-env` avec un message clair (`fix(ios): clean GEM_HOME, GEM_PATH, and RUBYLIB in pod wrapper`), puis pousser la branche.
- Écrire `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}` avec le résumé court et les commandes vérifiées.