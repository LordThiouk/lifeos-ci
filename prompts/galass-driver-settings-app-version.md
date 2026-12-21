# Tâche — Afficher la version de l'app dans les paramètres Galass_Driver juste avant Déconnexion (TDD rouge → vert)

## Objectif
Dans `Galass_Driver` (`feat/settings-app-version`), afficher la version de l'application dans l'écran Paramètres, **juste avant le bouton Déconnexion** (`Logout` / `Déconnexion`), lue dynamiquement au runtime (ex. `package_info_plus` déjà présent ou à ajouter proprement, format clair ex. `Version 1.2.4 (66)` ou `v1.2.4 (66)` cohérent avec le design discret des paramètres).

## Règle obligatoire — TDD strict (rouge → vert)
1. Exécuter `flutter pub get` et repérer l'écran Paramètres de `Galass_Driver` et la position exacte du bouton Déconnexion.
2. **ROUGE d'abord** : créer le test ciblé (ex. `test/presentation/screens/.../app_version_label_test.dart` ou `test/unit/app_version_label_test.dart`) qui vérifie le rendu de la version (nom + numéro de build) et/ou son placement avant Déconnexion, lancer `flutter test <ce_test>` et consigner la preuve **ROUGE** (échec avant implémentation).
3. **Implémentation** : créer le petit widget dédié (ex. `AppVersionLabel`) et l'insérer dans l'écran Paramètres juste avant le bouton Déconnexion (avec fallback propre si `PackageInfo` échoue en test/runtime, et import GetX/traduction correct si utilisé).
4. **VERT ensuite** :
   - `flutter analyze --no-fatal-infos --no-fatal-warnings` → 0 erreur
   - `flutter test <ce_test>` → **VERT**
   - `flutter test` complet → **100 % VERT** (0 failed ; si un test existant échoue, vérifier s'il est lié et le corriger).
5. Éléments obligatoires :
   - Une ligne dans `CHANGELOG.md` (section Unreleased / Added).
   - Mise à jour du fichier `docs/CODEMAPS/<module>.md` concerné si un codemap documente l'écran Paramètres (sinon le préciser).
   - Le test ciblé conservé dans le commit.
6. Ne pas pousser ni ouvrir de PR toi-même : committe proprement en local et écris `task_done.md` avec `{"status":"pass"}` et les preuves réelles rouge → vert.