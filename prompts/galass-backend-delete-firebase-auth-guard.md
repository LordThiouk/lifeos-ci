# Tâche : Garde-fou Rider/Driver avant suppression du compte Firebase Auth (PR #41)

## Contexte
Sur `LordThiouk/Galass_backend` (branche `fix/delete-account-firebase-auth`, PR #41), un même utilisateur peut avoir à la fois un compte **Rider** (`users`) et un compte **Driver** (`drivers`) partageant le même `firebase_uid` (même numéro de téléphone dans le même projet Firebase `galass`).

Actuellement, la PR #41 supprime le compte Firebase Auth dès qu'un compte est supprimé. **Risque critique** : si un chauffeur supprime son compte Driver alors qu'il a encore un compte Rider actif (ou inversement), on casserait son autre compte dans Firebase Auth.

## Règle métier à implémenter
Lors de la suppression d'un compte (`users` ou `drivers`) :
1. Capturer `$firebaseUid = $account->firebase_uid;` avant anonymisation.
2. Exécuter la transaction locale d'anonymisation (`is_deleted = Status::YES`, `firebase_uid = null`, etc.).
3. **Avant d'appeler `FirebaseAccountDeleter::deleteByUid($firebaseUid)`**, vérifier en base (après commit ou en excluant la ligne qui vient d'être supprimée) s'il reste un **autre compte actif** (`is_deleted = 0` / `Status::NO`, et `firebase_uid = $firebaseUid`) dans **la table `users` OU la table `drivers`** (vérifier avec `Schema::hasTable` / `Schema::hasColumn` pour rester compatible avec les tests SQLite partiels).
4. **Si un compte actif subsiste** (dans `users` ou `drivers`) avec ce `firebase_uid` → **NE PAS appeler Firebase Auth** (garder l'utilisateur dans Firebase pour son autre profil).
5. **Si aucun compte actif ne subsiste** dans `users` ni dans `drivers` avec ce `firebase_uid` → supprimer l'utilisateur dans Firebase Auth.

## Règles obligatoires (TDD strict + 3 éléments PR)
1. **TDD strict** :
   - Ajouter d'abord dans `core/tests/Feature/Auth/DeleteAccountDeletesFirebaseUserTest.php` les tests suivants :
     - Un utilisateur qui a à la fois un compte `users` actif et un compte `drivers` actif avec le même `firebase_uid` supprime son compte **Driver** → `FirebaseAccountDeleter` **n'est PAS appelé** (le compte Rider reste intact).
     - Inversement, s'il supprime son compte **Rider** alors que son compte **Driver** est actif → `FirebaseAccountDeleter` **n'est PAS appelé**.
     - S'il supprime ensuite le **second** compte (plus aucun compte actif ni dans `users` ni dans `drivers`) → `FirebaseAccountDeleter` **EST appelé** avec le `firebase_uid`.
   - Lancer `phpunit` **avant** la modification pour prouver le **test ROUGE**.
   - Implémenter le garde-fou dans `AnonymizesDeletedAccounts` (ou le service dédié) puis relancer `phpunit` pour prouver le **test VERT** (tous les tests doivent passer).
2. **`CHANGELOG.md`** : mettre à jour la ligne existante de la PR #41 pour mentionner la condition « uniquement si aucun compte actif Rider/Driver ne partage ce `firebase_uid` ».
3. **`docs/CODEMAPS/auth.md`** : mettre à jour la règle métier documentée pour préciser ce garde-fou cross-table (`users` + `drivers`).
4. Pousser sur `fix/delete-account-firebase-auth` (PR #41), sans fusionner, sans fichiers temporaires ni secrets.
