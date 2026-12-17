# Mission : Ajouter la configuration Shorebird OTA sur Galass_Rider (Galass Rider)

## Contexte
Codemagic est déjà configuré en mode Shorebird Release sur Galass Rider avec :
- Flutter : `3.44.8`
- Android : `--flavor android-production -t lib/main_prod.dart`
- iOS : `--flavor ios-production -t lib/main_prod.dart`
- Shorebird App ID (org Galass) : `2b9f476c-7f7c-48aa-8fb9-2ea719d44574`

## Travail exact à réaliser sur la branche `chore/shorebird-config-2026-12-17`
1. Créer `shorebird.yaml` à la racine du dépôt avec le contenu exact suivant (ce fichier ne contient aucun secret) :
```yaml
# Shorebird configuration for Galass Rider
app_id: 2b9f476c-7f7c-48aa-8fb9-2ea719d44574
flavors:
  android-production: 2b9f476c-7f7c-48aa-8fb9-2ea719d44574
  ios-production: 2b9f476c-7f7c-48aa-8fb9-2ea719d44574
auto_update: true
```
2. Mettre à jour `pubspec.yaml` pour déclarer `- shorebird.yaml` sous `flutter: -> assets:` (sans casser l'indentation ni les autres assets).
3. Mettre à jour `CHANGELOG.md` (ou le créer proprement s'il n'existe pas encore) avec une ligne datée du 2026-12-17 expliquant quoi, pourquoi et la référence à cette PR (ajout de `shorebird.yaml` pour activer les releases et patchs OTA Shorebird sur Android/iOS).
4. Vérifier s'il existe un fichier dans `docs/CODEMAPS/` qui couvre la configuration release/CI/build ; si oui, le mettre à jour brièvement pour mentionner `shorebird.yaml`, sinon indiquer dans le compte rendu qu'aucun codemap n'était concerné.
5. Ajouter un test automatisé ciblé `test/shorebird_config_test.dart` qui vérifie :
   - que `shorebird.yaml` existe à la racine,
   - qu'il contient `app_id: 2b9f476c-7f7c-48aa-8fb9-2ea719d44574` ainsi que les deux flavors `android-production` et `ios-production` pointant sur ce même `app_id`,
   - que `pubspec.yaml` référence `shorebird.yaml` dans ses assets.
6. Vérifier avec **Flutter `3.44.8`** (jamais `3.50.1`), installé dans `/tmp/flutter-sdk` en dehors du dépôt si absent :
   - `/tmp/flutter-sdk/bin/flutter test test/shorebird_config_test.dart`
   - `git status` propre (NE PAS commiter de `task_done.md` ni de fichier temporaire).
7. Commiter proprement sur la branche `chore/shorebird-config-2026-12-17`, pousser sur `origin`, et ouvrir une Pull Request vers `main` avec un résumé clair des fichiers modifiés et du résultat du test.