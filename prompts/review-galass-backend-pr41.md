# Revue pré-merge — Galass_backend PR #41 (`fix/delete-account-firebase-auth`)

Tu es un relecteur senior Laravel / sécurité en **lecture seule**.
**NE MODIFIE AUCUN FICHIER DU DÉPÔT. NE FAIS AUCUN COMMIT NI PUSH.**

## Contexte
Revue pré-merge de la PR #41 (`fix/delete-account-firebase-auth`, analysée depuis la branche `review/galass-backend-pr41`, base `origin/main`).
Objectif de la PR :
1. Lorsqu'un utilisateur (Rider ou Driver, web ou API) supprime son compte, supprimer aussi son utilisateur dans Firebase Auth (`firebase_uid`).
2. **Garde-fou Rider/Driver obligatoire** : NE JAMAIS supprimer le compte Firebase Auth si la personne possède encore au moins un autre compte actif (`is_deleted = 0`) portant le même `firebase_uid` dans `users` OU dans `drivers`.

## Ce que tu dois vérifier et rapporter en détail
1. Inspecter le diff complet `git diff origin/main...HEAD` et la liste des fichiers modifiés.
2. Vérifier chaque point d'entrée de suppression de compte (API User, Web User, API Driver, `AnonymizesDeletedAccounts`, `FirebaseAccountDeleter`, `FcmAccessTokenResolver`) :
   - Le `firebase_uid` est-il bien lu AVANT l'anonymisation ?
   - Le garde-fou vérifie-t-il bien à la fois `users` ET `drivers` (`is_deleted = 0`, en excluant le compte en cours de suppression ou après l'avoir marqué supprimé) ?
   - Cas limites : `firebase_uid` null/vide, échec HTTP Firebase, absence de credentials/config Firebase (fail-safe : ne casse pas la suppression locale, log propre sans exposer de secret/token).
   - Aucune régression sécurité ou fuite de secret.
3. Vérifier `CHANGELOG.md`, `docs/CODEMAPS/auth.md`, `git diff --check`, `php -l` sur tous les fichiers PHP touchés, et l'absence de fichiers temporaires/inutiles.
4. Exécuter réellement PHPUnit sur `core/tests/Feature/Auth/DeleteAccountDeletesFirebaseUserTest.php` et sur les autres tests d'authentification / suppression de compte pertinents, en rapportant les compteurs exacts (tests, assertions, échecs).
5. Donner un verdict explicite **PASS** ou **FAIL** avec la liste complète de tes constats (bloquants / non bloquants).