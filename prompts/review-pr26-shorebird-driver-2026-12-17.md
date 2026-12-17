# Mission : Revue pré-merge (LECTURE SEULE) de Galass_Driver PR #26 (configuration Shorebird)

## Règles strictes
- **LECTURE SEULE :** ne modifie, ne commite et ne pousse aucun fichier sur la branche `chore/shorebird-config-2026-12-17`. Si tu crées un fichier temporaire, supprime-le avant la fin ; `git status` doit rester propre.
- **Flutter épinglé à `3.44.8`** (JAMAIS `3.50.1`), installé dans `/tmp/flutter-sdk` en dehors du dépôt si absent.

## Contrôles obligatoires à exécuter et rapporter avec sorties brutes
1. Inspecte le diff exact contre `origin/main` (`git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`) :
   - `shorebird.yaml` à la racine contient exactement `app_id: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93`, `flavors:` avec `android-production: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93` et `ios-production: 89678bd0-39bf-4b06-8c30-bfa35fcb9c93`, et `auto_update: true`.
   - `pubspec.yaml` déclare `- shorebird.yaml` sous `flutter: -> assets:` sans casser le YAML ni les autres assets.
   - `CHANGELOG.md` contient une entrée claire du 2026-12-17 (quoi, pourquoi, PR).
   - `docs/CODEMAPS/` cohérent.
   - `test/shorebird_config_test.dart` teste réellement le fichier et les assets.
   - Aucun fichier parasite (`task_done.md`, temporaire) ni aucun secret.
2. Exécute avec Flutter `3.44.8` (`/tmp/flutter-sdk/bin/flutter`) :
   - `/tmp/flutter-sdk/bin/flutter --version`
   - `/tmp/flutter-sdk/bin/flutter pub get`
   - `/tmp/flutter-sdk/bin/flutter test test/shorebird_config_test.dart`
   - `/tmp/flutter-sdk/bin/flutter analyze test/shorebird_config_test.dart`
3. **Preuves obligatoires :** inclus la **sortie brute** de `flutter test test/shorebird_config_test.dart` et `git diff --stat origin/main...HEAD` dans ton compte rendu final ET poste la revue complète en commentaire sur la PR #26 (`gh pr comment 26 --repo LordThiouk/Galass_Driver --body "..."`).
4. Termine par un verdict explicite : `VERDICT: PASS` ou `VERDICT: FAIL` (avec les anomalies exactes si FAIL).