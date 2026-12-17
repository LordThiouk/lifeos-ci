# Tâche opencode — Galass_backend — retours client du 17/12/2026 (4 correctifs)

Dépôt cible : `LordThiouk/Galass_backend`
Branche de travail : `fix/client-feedback-2026-12-17` (créée depuis `main` @ `1a43436634e4e222ba5ab4d4769721c174b20849`)
Le code Laravel est dans `core/`.

## Règles générales (obligatoires)
- Travaille UNIQUEMENT sur la branche `fix/client-feedback-2026-12-17`. Ne pousse JAMAIS sur `main`, ne fusionne rien, ne fais jamais de force push.
- ZÉRO régression : toute la suite de tests existante doit continuer à passer.
- Périmètre strict : ne modifie que les fichiers nécessaires aux 4 correctifs ci-dessous. N'ajoute qu'UNE nouvelle migration (pour `rider_rules.url`). Ne modifie AUCUNE migration existante, AUCUN fichier `.github/workflows`, aucune dépendance (`composer.json`/`composer.lock`), aucun fichier hors sujet.
- Avant de coder, inspecte le schéma réel (migrations dans `core/database/migrations`, modèles, `$fillable`, contraintes uniques, longueurs et nullabilité des colonnes `mobile`, `email`, `username`, `firebase_uid`). Adapte les valeurs anonymisées aux colonnes (longueur, NULL autorisé ou non, index unique).
- Recherches : exclus `vendor`, `node_modules`, `.git`, `storage`, `public` des `rg`/`grep`/`find` (ex. `rg --glob '!vendor' --glob '!node_modules'`) et arrête-toi après deux recherches vides.
- Points de sauvegarde : fais un commit `wip: <étape>` après chaque correctif terminé et au moins toutes les 20 minutes, et pousse sur `fix/client-feedback-2026-12-17`. Le job est limité à 28 minutes : avance étape par étape.
- Aucun secret réel dans le code ni dans les tests : génère les valeurs factices pendant le test si besoin, n'écris jamais de vraie clé en dur.

## Correctif 1 — Enregistrer le prénom et le nom du chauffeur à l'authentification Firebase
Problème : l'écran d'inscription de l'app Driver envoie `firstname` et `lastname`, mais le backend les ignore ; l'écran suivant « compléter le profil » les redemande donc vides.
- Fichier : `core/app/Http/Controllers/Api/Driver/Auth/FirebaseAuthController.php` (`authenticate` / `createFirebaseDriver`).
- Accepte `firstname` et `lastname` optionnels (chaînes, `trim`, longueur max 40 ou limite de la colonne) :
  - à la création d'un nouveau chauffeur Firebase, enregistre-les ;
  - si le chauffeur existe déjà mais que son profil est incomplet et que ces champs sont vides, remplis-les s'ils sont fournis (ne jamais écraser un nom déjà renseigné).
- Reste compatible avec les anciens clients qui n'envoient pas ces champs (validation `nullable|string`).

## Correctif 2 — La suppression de compte libère le numéro et le firebase_uid pour une réinscription immédiate (Driver + Rider)
Contexte : phase de test ; le client veut qu'un utilisateur puisse supprimer son compte depuis l'app et se réinscrire aussitôt avec le même numéro pour retester tout le parcours (profil, documents, véhicule).
Fichiers : `core/app/Http/Controllers/Api/Driver/DriverController.php::deleteAccount()` et `core/app/Http/Controllers/Api/User/UserController.php::deleteAccount()`.
- Garde la suppression logique (`is_deleted = Status::YES`) pour conserver tout l'historique des courses, paiements et finances. Ne supprime JAMAIS physiquement une ligne.
- Révoque TOUS les tokens Sanctum du compte (`$user->tokens()->delete()`), pas seulement le token courant (côté Driver, vérifie ce qui est fait aujourd'hui).
- Dans le middleware de statut (`CheckStatus` et/ou le middleware de statut chauffeur équivalent), rejette toute requête si `is_deleted == Status::YES` (session déjà ouverte coupée immédiatement), avec une réponse cohérente (401/403) sans casser les autres contrôles existants (compte banni, etc.).
- Libère / anonymise les identifiants uniques de la ligne supprimée :
  - `firebase_uid = null` (ou valeur unique si la colonne refuse NULL) ;
  - `mobile` anonymisé : `null` si la colonne l'autorise, sinon un marqueur court et unique de type `del<id>` adapté à la longueur et à l'unicité ;
  - `email = 'deleted_' . $id . '_' . time() . '@deleted.local'` en respectant la longueur de la colonne ;
  - `username = 'deleted_' . $id . '_' . time()` en respectant la longueur et l'unicité de la colonne ;
  - efface les tokens d'appareil (`device_tokens` ou table liée) s'il y en a.
  - Fais tout cela dans une transaction.
- Défense en profondeur : dans `FirebaseAuthController` (Driver ET User), vérifie que les recherches par `mobile` / `firebase_uid` (`mobileExists`, connexion, vérification d'unicité, cas `account_deleted`) ne bloquent que sur des comptes NON supprimés (`is_deleted == Status::NO`), pour qu'un ancien compte supprimé ne provoque jamais `mobile_taken`, `firebase_uid_taken` ou `account_deleted`.
- Vérifie aussi les autres endroits qui bloquent une inscription avec un numéro déjà utilisé (ex. inscription classique, OTP) et applique la même règle sans changer le comportement pour les comptes actifs.
- Résultat attendu : un chauffeur ou un client qui supprime son compte depuis l'app peut se RÉINSCRIRE IMMÉDIATEMENT de zéro avec EXACTEMENT le même numéro et le même firebase_uid.

## Correctif 3 — Admin « Véhicules non vérifiés »
États véhicule (`vv`) : `0` = non soumis ou rejeté, `2` = soumis en attente d'approbation, `1` = approuvé.
- Aujourd'hui, la page admin « Véhicules non vérifiés » (route `admin.driver.vehicle.unverified`) ne liste que `vv = 0`.
- Fichier : `core/app/Http/Controllers/Admin/ManageDriversController.php` (`vehicleUnverified`) et/ou le scope utilisé (`Driver::scopeVehicleUnverified` ou autre).
- La page doit lister TOUS les véhicules NON approuvés : `vv != Status::VERIFIED`, donc `vv = 0` ET `vv = 2`.
- La page « Véhicules en attente de vérification » (`vv = 2` seul) doit rester inchangée et fonctionner comme avant.
- Si le scope `vehicleUnverified` est utilisé ailleurs (compteurs du menu, tableau de bord), vérifie l'impact ; si le compteur du menu doit rester cohérent avec la liste, adapte-le, sinon ne touche à rien d'autre.

## Correctif 4 — URL optionnelle sur les Règles (`rider_rules`), lien CGU
- Ajoute une NOUVELLE migration Laravel qui ajoute `url` nullable à la table `rider_rules` : `$table->string('url', 500)->nullable();`, avec `down()` qui supprime la colonne.
- Modèle `RiderRule` : ajoute `url` à `$fillable` si `$fillable` est utilisé.
- `RiderRuleController` (admin) : valide `url` comme `nullable|url|max:500` et restreins aux schémas `http`/`https` uniquement (ex. règle `url:http,https` ou regex `^https?://`), rejette `javascript:`, `data:`, etc. Enregistre la valeur (vide => `null`).
- Vue Blade admin de création/édition des Rider Rules : ajoute un champ optionnel « URL (lien CGU) ».
- API Driver de vérification véhicule (`core/app/Http/Controllers/Api/Driver/DriverController.php`, là où `rider_rules` est renvoyé) : inclus `url` dans chaque objet règle (sans retirer aucun champ existant).

## Tests anti-régression (obligatoires)
Ajoute des tests automatisés PHPUnit (ou Pest si le dépôt l'utilise) couvrant CHACUN des 4 correctifs :
1. L'authentification Firebase chauffeur enregistre `firstname`/`lastname` à la création ; sans ces champs, l'inscription fonctionne toujours comme avant.
2. Driver et User `deleteAccount` : tous les tokens sont révoqués ; `is_deleted = 1` ; numéro / firebase_uid / email / username libérés ; l'ancienne ligne supprimée existe toujours (historique conservé) ; une requête avec un ancien token est rejetée ; une réinscription immédiate avec exactement le même numéro et le même firebase_uid réussit sans `mobile_taken` / `firebase_uid_taken` / `account_deleted`.
3. Admin `vehicleUnverified` renvoie les chauffeurs `vv = 0` ET `vv = 2`, et exclut `vv = 1` ; `vehicleVerifyPending` renvoie toujours seulement `vv = 2`.
4. Admin `RiderRule` création/modification : accepte une URL `https://` valide, accepte une URL vide/null, rejette `javascript:` et toute URL non http(s) ; l'API Driver renvoie `url` dans chaque règle.

Utilise la base de test existante du dépôt (sqlite en mémoire ou config phpunit.xml) ; ne modifie pas la config de test sauf nécessité absolue, et explique-le alors.

Lance ensuite TOUTE la suite de tests existante + les nouveaux tests (`cd core && php artisan test` ou `./vendor/bin/phpunit`) et note les nombres exacts de tests réussis / échoués / ignorés, avant et après tes changements si possible.

## Livraison
- Commits propres avec messages clairs, poussés sur `fix/client-feedback-2026-12-17`.
- Ouvre une PR vers `main` (ou mets à jour la PR existante de cette branche) avec :
  - un résumé simple de chaque correctif (1 à 4) et des fichiers modifiés ;
  - la liste des nouveaux tests ;
  - la sortie exacte des tests (nombres de réussites/échecs), sans rien inventer ;
  - la mention de la migration à exécuter au déploiement (`php artisan migrate`).
- Dans ton compte rendu final, donne : branche, SHA du dernier commit, URL de la PR, liste des fichiers modifiés, résultats exacts des tests, et tout point non terminé.
