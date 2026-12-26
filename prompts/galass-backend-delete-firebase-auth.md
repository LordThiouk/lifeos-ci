# Tâche : Supprimer aussi le compte Firebase Auth lors d'une suppression de compte (`Galass_backend`)

## Contexte
Sur `LordThiouk/Galass_backend` (branche `fix/delete-account-firebase-auth`), quand un utilisateur (passager ou chauffeur) supprime son compte, `core/app/Traits/AnonymizesDeletedAccounts.php` anonymise la ligne en base (`is_deleted = 1`, `firebase_uid = null`, `mobile = null`, révocation tokens), mais **l'utilisateur reste présent et actif dans Firebase Auth**.
Conséquence constatée en prod : un ancien client ayant supprimé son compte garde son `firebase_uid` / numéro dans Firebase Auth et rencontre des blocages OTP à la réinscription.

## Objectifs
1. **Recenser tous les points de suppression de compte** dans `Galass_backend` :
   - Passager (`UserController::deleteAccount` ou équivalent sur `POST delete-account`)
   - Chauffeur (`DriverController::accountDelete` sur `POST delete-account`)
   - Admin (`ManageUsersController` / `ManageDriversController` s'il existe une suppression ou anonymisation admin).
   - Vérifier que **tous** passent par le même flux propre (capture du `firebase_uid` **avant** qu'il soit effacé en base par `deleteAccountKeepingHistory()`).
2. **Créer un service dédié** (ex. `core/app/Services/Firebase/FirebaseAccountDeleter.php` ou `FirebaseAuthAdminService.php`) qui :
   - Utilise `google/apiclient` (déjà dans `core/composer.json`) et le fichier/config de compte de service Firebase déjà utilisé par le backend (inspecter `core/app/Notify/Push.php` et `core/config/firebase.php` pour réutiliser exactement la même source de credentials et le `project_id`, sans ajouter de dépendance inutile ni aucun secret en dur).
   - Appelle l'API officielle Firebase Identity Toolkit (`POST https://identitytoolkit.googleapis.com/v1/projects/{projectId}/accounts:delete` avec `{"localId": "<firebase_uid>"}` et le Bearer token OAuth2 du service account, scope `https://www.googleapis.com/auth/identitytoolkit`).
   - Gère proprement les cas limites :
     - Si `firebase_uid` est vide / null / commence par `deleted_` → ne rien appeler (no-op).
     - Si Firebase renvoie `USER_NOT_FOUND` (déjà supprimé) → considéré comme succès (idempotent).
     - Si l'appel Firebase échoue (erreur réseau ou credentials absents en env de test) → logger une erreur claire (`Log::warning` / `Log::error` sans jamais logger de token ni de secret) **sans casser la transaction de suppression locale** (ou comportement clair, documenté et testé).
   - Peut être injecté/mocké facilement dans les tests Feature/Unit.
3. **Brancher ce service dans la suppression de compte** (passager, chauffeur, et admin si applicable) :
   - Capturer `$firebaseUid = $account->firebase_uid;` avant `deleteAccountKeepingHistory($account)`.
   - Appeler la suppression Firebase Auth **après** commit de la transaction locale (`DB::afterCommit(...)` ou juste après `DB::transaction(...)`), pour ne jamais supprimer dans Firebase si la transaction DB échoue.

## Règles obligatoires (TDD strict + 3 éléments PR)
1. **TDD strict** :
   - Écrire d'abord les tests Feature/Unit ciblés (ex. `core/tests/Feature/Auth/DeleteAccountDeletesFirebaseUserTest.php`) prouvant :
     - qu'un `POST delete-account` (Rider ET Driver) déclenche la suppression du `firebase_uid` capturé avant anonymisation ;
     - que si `firebase_uid` est null/vide, aucun appel Firebase n'est fait ;
     - que si Firebase renvoie `USER_NOT_FOUND` ou une erreur réseau, la suppression locale réussit quand même et l'erreur est loguée sans fuite de secret.
   - Lancer `phpunit` **avant** le fix pour prouver le **test ROUGE**.
   - Implémenter le service et son branchement, puis relancer `phpunit` pour prouver le **test VERT** + relancer `DriverFirebaseNameAndAccountReRegistrationTest` (tous les tests doivent passer).
2. **`CHANGELOG.md`** : ajouter une ligne claire (quoi, pourquoi, référence à la PR).
3. **`docs/CODEMAPS/auth.md`** (ou fichier codemap existant concerné) : documenter le cycle de suppression de compte (DB + Firebase Auth `accounts:delete`).
4. **Ouvrir une PR propre** sur `LordThiouk/Galass_backend` (`fix/delete-account-firebase-auth` → `main`), sans fusionner, sans laisser de fichiers temporaires ni de secrets.
