# Tâche ciblée : afficher la version de l'app dans les paramètres juste avant Déconnexion (`Galass_Driver`)

## Demande de Papa
Afficher la version de l'application (ex. `Version 1.1.4 (114)`, lue dynamiquement depuis `pubspec.yaml` au runtime via `package_info_plus` ou le mécanisme déjà utilisé dans le projet — ne jamais écrire la version en dur) dans l'écran Paramètres / menu profil de `Galass_Driver`, **juste avant le bouton Déconnexion / Logout**.

## Objectif strict
1. Vérifier dans `pubspec.yaml` si `package_info_plus` (ou un helper de version existant) est déjà présent dans le projet ; réutiliser ce qui existe en priorité, ou ajouter `package_info_plus` proprement si absent.
2. Repérer l'écran / drawer / menu Paramètres où se trouve le bouton Déconnexion / Logout dans `Galass_Driver`.
3. Afficher la ligne / section de version (format lisible et discret, cohérent avec le design existant de l'écran, ex. `Version X.Y.Z (N)` ou la clé i18n existante pour "Version") **juste avant le bouton Déconnexion**.
   - Gérer proprement l'état de chargement / erreur (ne jamais planter si `PackageInfo.fromPlatform()` échoue en test ou avant résolution).
   - Respecter les traductions existantes (fr / en si applicable).
4. **3 éléments obligatoires hors ISA** :
   - Ajouter une ligne dans `CHANGELOG.md` (quoi, pourquoi).
   - Mettre à jour `docs/CODEMAPS/<module>.md` si un codemap couvre l'écran Paramètres / Profil (sinon le noter dans `/tmp/task_done.md`).
   - Ajouter au moins un test ciblé (Dart unit/widget test) qui vérifie le formatage / l'affichage de la version juste avant Déconnexion.
5. Commiter sur `feat/settings-app-version` (`feat(settings): display app version right before logout`) et pousser la branche.
6. Écrire `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}` avec les fichiers modifiés, le format affiché et le test ajouté.