# Fix username case (lowercase) — Galass_backend

Repo : LordThiouk/Galass_backend. Travailler sur la branche `fix/username-lowercase-2026-12-17` (créée depuis `main` si absente).

Objectif : gérer la casse de `username` en interne lors de la complétion de profil, pour Rider ET Driver.

1. Dans `core/app/Http/Controllers/Api/User/UserController.php` (`userDataSubmit`) et `core/app/Http/Controllers/Api/Driver/DriverController.php` (`driverDataSubmit`) :
   - Normaliser `username` AVANT le `Validator::make` :
     `$username = strtolower(trim((string) $request->input('username', '')));`
     puis `$request->merge(['username' => $username]);` si fourni / non vide.
     Garder la règle `required|min:6` + `Rule::unique(...)->where('is_deleted', Status::NO)`.
   - Vérifier `preg_match("/[^a-z0-9_]/", $username)` avec un message sans mention de majuscules : `'No special character or space in username'`.
   - Enregistrer `$user->username = $username` / `$driver->username = $username`.
   - Chercher (grep) d'autres endroits de `profile_complete` / `userDataSubmit` / `driverDataSubmit` qui rejettent les majuscules sur `username`, et les harmoniser si besoin (rester minimal).

2. Ajouter des tests PHPUnit dédiés (ex. `core/tests/Feature/Auth/UsernameCaseNormalizationTest.php`) couvrant Rider ET Driver :
   - `Mamour_96` accepté et stocké en `mamour_96`.
   - Doublon insensible à la casse (`MAMOUR_96` alors que `mamour_96` existe sur un compte actif) rejeté par unicité.
   - Caractère spécial ou espace (`Mamour 96`, `Mamour@96`) toujours rejeté.

3. Lancer `cd core && php artisan test` : 0 échec. Puis vérifier `git status --porcelain` vide après commit (aucun fichier parasite, aucun `.jpg` ni `task_done.md` dans le dépôt).

4. Faire un commit propre (ne pas pousser, le harnais s'en charge).
   Écrire `/tmp/task_done.md` avec `{"status":"pass"}` en 1re ligne, puis le SHA du commit, les fichiers touchés et la ligne réelle du résultat PHPUnit.
