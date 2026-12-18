# Mission : Fastlane + Shorebird sur Galass Rider (préparation migration Codemagic → GitHub Actions galass-ci)

## Contexte (lu via l'API GitHub sur main 8013dd07)
- `fastlane/Fastfile` actuel :
  - Android : lanes `build`, `internal`, `alpha`. Toutes passent par `flutter_build_aab!` qui lit `RIDER_KEYSTORE_PATH` (défaut `~/Desktop/galass-signing/galass-rider.jks`), `RIDER_KEY_ALIAS` (défaut `galass-rider`), `RIDER_KEYSTORE_PASSWORD`/`RIDER_KEY_PASSWORD` (fallback `KEYSTORE_PASSWORD`/`KEY_PASSWORD`), pose `CM_KEYSTORE_PATH`, `CM_KEY_ALIAS`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_PASSWORD` (lus par `android/app/build.gradle.kts`), puis lance `flutter build appbundle --release` + flags de version + `--no-pub` si `FLUTTER_PUB_GET=0`. Sortie attendue : `build/app/outputs/bundle/release/app-release.aab`.
  - iOS : lanes `beta` (TestFlight) et `release` (ASC + soumission). `match_appstore!` (sauté si `SKIP_MATCH=1`, readonly sauf `MATCH_READONLY=0`), puis `gym_ios_release!` qui fait `flutter build ios --config-only --release`, épingle la signature manuelle match (`update_code_signing_settings`, profil `match AppStore sn.galass.galassrider`), puis `build_app` (scheme `Runner`, export `app-store`). `release` réutilise l'IPA si `SKIP_IOS_BUILD=1`. Clé API ASC via `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH`.
  - Play JSON : `GOOGLE_PLAY_JSON_KEY` (défaut `~/Desktop/galass-signing/google-play-key.json`). Bundle id / package : `sn.galass.galassrider`.
- `shorebird.yaml` : app_id `2b9f476c-7f7c-48aa-8fb9-2ea719d44574`. Les releases store actuelles `1.1.3+113` ont été compilées par Codemagic en Flutter `3.44.8`.
- Shorebird signale un bug connu : les builds iOS faits avec Flutter `3.44` antérieur à `3.44.9` (révision `0cae2fc0a4`) peuvent crasher sur iOS après installation d'un patch OTA. La prochaine release store doit donc être compilée en Flutter `3.44.9` (`0cae2fc0a4` ou plus récent de la ligne 3.44).

## Travail à réaliser sur `feat/fastlane-shorebird-ci`
1. **Relis** `fastlane/Fastfile`, `fastlane/Matchfile`, `android/app/build.gradle.kts`, `docs/RELEASE.md`, `docs/CODEMAPS/ci.md` avant de modifier quoi que ce soit.
2. Adapte `fastlane/Fastfile` pour supporter **`USE_SHOREBIRD=1`** :
   - **Android** : quand `USE_SHOREBIRD=1`, `flutter_build_aab!` construit l'AAB avec `shorebird release android --artifact=aab` (mêmes flags de version `--build-name`/`--build-number`, `--no-pub` si applicable), en gardant exactement la même préparation des variables `CM_KEYSTORE_*`. Ajoute `--flutter-version=<v>` avec `v = ENV["SHOREBIRD_FLUTTER_VERSION"]` s'il est non vide, sinon `3.44.9`. Vérifie que l'AAB produit existe (cherche le chemin réel produit par Shorebird ; s'il diffère de `app-release.aab`, gère-le proprement). Quand `USE_SHOREBIRD` est absent ou différent de `1`, le comportement actuel (`flutter build appbundle`) doit rester **strictement inchangé**.
   - **iOS** : quand `USE_SHOREBIRD=1`, après `match_appstore!` et l'épinglage de la signature manuelle match, produis l'IPA avec `shorebird release ios` (export `app-store`, via `--export-options-plist` généré dans `build/` à partir du profil match et de l'équipe `C92A9Y4YGH`, ou autre intégration propre documentée), avec `--flutter-version` selon la même règle (défaut `3.44.9`), puis l'upload TestFlight / App Store Connect reste fait par les lanes Fastlane existantes (`upload_to_testflight`, `upload_to_app_store`). Ne reconstruis pas ensuite avec `gym`/`build_app` (cela perdrait le moteur Shorebird). L'IPA doit se retrouver au chemin attendu par la lane `release` (`build/ios/GalassRider-<version>.ipa`) ou la lane doit lire le chemin réel. Sans `USE_SHOREBIRD=1`, comportement actuel inchangé. Respecte `SKIP_IOS_BUILD=1`.
   - Ajoute `--no-confirm` (ou équivalent non interactif) aux commandes Shorebird pour la CI. Ne passe jamais `--flavor`.
   - Échoue clairement si `USE_SHOREBIRD=1` et que la commande `shorebird` est introuvable.
3. Vérifie la syntaxe Ruby : `ruby -c fastlane/Fastfile`.
4. **Test ciblé** (règle Papa du 17/12/2026) : ajoute `test/fastlane_shorebird_test.dart` (test Dart lisant le fichier, comme `test/shorebird_config_test.dart`) qui verrouille :
   - la présence du mode `USE_SHOREBIRD` dans `fastlane/Fastfile` ;
   - la présence de `shorebird release android` et `shorebird release ios` ;
   - la conservation de `flutter build appbundle` (mode local) ;
   - le défaut `3.44.9` et la variable `SHOREBIRD_FLUTTER_VERSION` ;
   - l'absence de `--flavor` et de `3.50.1` dans le Fastfile.
   Lance `flutter test test/fastlane_shorebird_test.dart test/shorebird_config_test.dart` et rapporte la sortie réelle.
5. **CHANGELOG.md** : sous `## [Unreleased]`, ajoute une ligne (quoi : Fastlane supporte `USE_SHOREBIRD=1` pour construire les releases store Android/iOS avec Shorebird ; pourquoi : préparer la migration Codemagic → GitHub Actions `galass-ci` et passer à Flutter 3.44.9 pour le bug de patch iOS ; référence : « PR à venir » ou le numéro si connu).
6. **Docs** : mets à jour `docs/RELEASE.md` et `docs/CODEMAPS/ci.md` : mode `USE_SHOREBIRD=1`, variables (`SHOREBIRD_FLUTTER_VERSION`, défaut `3.44.9`), commandes, et la recommandation de compiler la prochaine release store en Flutter `3.44.9` (révision `0cae2fc0a4`) pour corriger le crash iOS connu après patch sur `3.44.8`. Ne change pas la version Flutter du projet ailleurs.

## Règles d'exécution (obligatoires)
- Tu travailles dans le dépôt cible `LordThiouk/Galass_Rider`, sur la branche `feat/fastlane-shorebird-ci` déjà checkout. Ne touche jamais `main`, ne fusionne rien, ne crée aucun tag ni release, ne lance aucun build Codemagic, Shorebird ou store.
- Fais un commit `wip: <étape>` après chaque sous-étape terminée (et au moins toutes les 20 min).
- Dans chaque `rg`, `grep`, `find` ou glob, exclus `node_modules`, `.git`, `dist`, `build`, `.dart_tool`, `ios/Pods`, `vendor`. Arrête-toi après deux recherches vides.
- **Aucun secret ni valeur sensible en dur** (mot de passe, token, clé, contenu .jks/.p8/JSON). Les chemins par défaut locaux déjà présents dans le Fastfile peuvent rester tels quels.
- Ne commite **pas** `task_done.md` ni aucun fichier temporaire, log, lock parasite ou artefact de build. Écris ton résumé dans `/tmp/task_done.md` (hors dépôt). Si le harnais le demande dans le dépôt, signale-le dans le résumé.
- N'utilise **jamais** Flutter `3.50.1`. Si tu dois lancer Flutter, utilise `3.44.8` (ou `3.44.9` si tu documentes ce choix), installé hors du dépôt (ex. `/tmp/flutter-sdk`).
- Ne modifie **pas** `shorebird.yaml` ni `test/shorebird_config_test.dart` (les clés `flavors` `android-production` / `ios-production` y sont verrouillées ; le projet n'a PAS de flavors Flutter : ne passe jamais `--flavor` ni `-t lib/main_prod.dart`).
- Avant de finir : lance `gitleaks` sur la branche si disponible (`gitleaks detect --source . --no-banner --redact` ou `gitleaks git .`), vérifie `git status` propre, et liste dans le résumé les fichiers modifiés + les commandes de test exécutées avec leur sortie réelle (n'invente aucun résultat).
