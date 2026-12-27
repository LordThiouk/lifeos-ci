# Résolution de conflit CHANGELOG.md — Galass_backend PR #41 (`fix/delete-account-firebase-auth`)

## Objectif
Mettre à jour la branche `fix/delete-account-firebase-auth` avec `origin/main` en résolvant uniquement le conflit add/add sur `CHANGELOG.md`, sans toucher au reste du code ni fusionner sur `main`.

## Consignes
1. Fais `git fetch origin` puis `git merge origin/main` (ne fais PAS de force-push ; un commit de merge propre sur `fix/delete-account-firebase-auth` suffit).
2. Résous le conflit sur `CHANGELOG.md` en conservant **les deux entrées** proprement :
   - L'entrée de la PR #42 (`2026-12-26 — fix/notifications-fr-vehicle → main`) venue de `origin/main`.
   - L'entrée de la PR #41 (suppression compte Firebase Auth avec garde-fou Rider/Driver, `fix/delete-account-firebase-auth`).
3. Vérifie qu'aucun marqueur de conflit (`<<<<<<<`, `=======`, `>>>>>>>`) ne reste et que `git diff --check` passe.
4. Lance `php artisan test --filter=DeleteAccountDeletesFirebaseUserTest` (dans `core/`) pour confirmer que les tests restent verts après le merge de `origin/main`.
5. Commite le merge sur `fix/delete-account-firebase-auth` et pousse la branche. Ne fusionne PAS sur `main`.