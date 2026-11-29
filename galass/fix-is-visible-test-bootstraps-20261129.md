# Correctif minimum : 11 tests PHPUnit rouges sur integration/ms-lot-20261129

Branche cible uniquement : `integration/ms-lot-20261129` (déjà extraite et active). Jamais `main` ni `master`.

PHPUnit galass-ci run 46210409505 : 11 failed, 317 passed (2202 assertions). SQLite `:memory:` (phpunit.xml). Ces tests ne lancent pas les migrations Laravel : ils créent les tables à la main.

## Lectures déjà faites (ne les refais pas longuement)

### La valeur par défaut de production est BONNE — ne la « corrige » pas
- Migration `core/database/migrations/2026_11_26_000001_add_order_visible_to_services.php` ligne 17 : `$table->boolean('is_visible')->default(true)`.
- SQL compagnon `core/database/sql/2026_11_26_services_order_visible.sql` : `is_visible TINYINT(1) NOT NULL DEFAULT 1`.
- Filtre réel : `App\Models\Service::scopeVisible` (`core/app/Models/Service.php` lignes 26-31) : `where('is_visible', true)->orWhereNull('is_visible')`. Commentaire : null = lignes héritées, traitées comme visibles.
- `RideRepo::getActiveServices` : `Service::active()->visible()->ordered()`.
- `RideRepo::findActiveService` : `Service::active()->visible()` si `$visibleOnly` (défaut true).
- Admin : `ServiceController::store` (`core/app/Http/Controllers/Admin/ServiceController.php`) : un nouveau service (`$id` vide) reçoit `$service->is_visible = true` (ligne 41) ; le formulaire (`core/resources/views/admin/services/index.blade.php`) est un `<select>` Visible Oui=1 / Non=0, première option = Oui, et le JS d'ajout force `val('1')` (ligne 285). Ce n'est pas un bug de production. Ne touche ni le contrôleur, ni le modèle, ni la vue, ni le filtre, ni la migration.

### Pourquoi les 11 tests échouent
Les bootstraps de test créent `services` SANS `is_visible` ni `sort_order`, et les INSERT/UPDATE d'un service `id=1` « Standard » n'écrivent pas `is_visible`.

Alors `findActiveService` ne trouve pas le service → `RideService::createRide` renvoie `serviceError('validation_error', 'This service is currently unavailable')` (vers la ligne 85). Les assertions HTTP reçoivent 422 au lieu de 200. `getActiveServices()` renvoie une collection vide : `MultiStopFareTest` a bien `remark=ride_data` et la distance, mais `data.services` est vide.

Échecs du run 46210409505 :
- `RideCreateForcesRecommendAmountTest` ×3 : attend `ride_create_success` / `success`, reçu `validation_error` / `error` (appels directs à `createRide`, route et tarif stubés : la seule `validation_error` possible à ce stade est le service indisponible).
- `DispatchRideIntegrationTest`, `MultiStopRideIntegrationTest`, `MultiStopCreateTest` ×2, `MultiStopDetailTest`, `MultiStopDispatchTest`, `MultiStopFareTest` (create) : 422 au lieu de 200 sur `POST /api/ride/create`.
- `MultiStopFareTest::test_fare_and_distance_sums_segment_distances_for_two_stops` : `assertNotEmpty($services)` échoue.

Fichiers qui créent le schéma `services` à la main (à corriger) :
- `core/tests/Concerns/BootstrapsDispatchTestDatabase.php` (`Schema::create('services')` + insert, seulement `id, name, timestamps`).
- `core/tests/Concerns/BootstrapsMultiStopTestDatabase.php` (`Schema::table('services')` ajoute status/tarifs, pas `is_visible`/`sort_order`).
- `core/tests/Feature/Dispatch/RideCreateForcesRecommendAmountTest.php` (`bootstrapDatabase()` : `Schema::create('services')` + insert, sans ces colonnes).
- `core/tests/Feature/Integration/DispatchRideIntegrationTest.php` (`bootstrapIntegrationTables()` : `Schema::table('services')` sans ces colonnes) — seulement si le correctif du trait ne suffit pas.

## Correctif demandé (le minimum, tests uniquement)

1. Ajouter les colonnes au schéma de test, avec les mêmes défauts que la migration : `is_visible` boolean `default(true)`, `sort_order` unsignedInteger `default(0)` (via `Schema::create` et/ou `Schema::table` + `hasColumn`, comme les tests admin du lot qui passent déjà).
2. Sur les insert/update des services de ces bootstraps, poser explicitement `is_visible => true` (et `sort_order` si tu touches l'insert).
3. Ne change pas les assertions des 11 tests pour les faire passer. Ne « corrige » pas en désactivant `visible()` dans le code applicatif.

### Fichiers autorisés
- `core/tests/Concerns/BootstrapsDispatchTestDatabase.php`
- `core/tests/Concerns/BootstrapsMultiStopTestDatabase.php`
- `core/tests/Feature/Dispatch/RideCreateForcesRecommendAmountTest.php`
- `core/tests/Feature/Integration/DispatchRideIntegrationTest.php` (bootstrap seulement, si besoin)
- Autres fichiers sous `core/tests/` uniquement si un bootstrap du même type (table `services` créée à la main sans ces colonnes) est nécessaire pour une suite verte. Pas de changement des tests admin du lot déjà verts (`ServiceOrderVisibilityTest`, `HiddenServiceRideTest`, `RiderServiceListOrderTest`) sauf besoin réel et minimal.

### Fichiers interdits
Toute modification hors `core/tests/` : notamment `Service.php`, `ServiceController.php`, les vues blade, `RideRepo.php`, `RideService.php`, la migration `2026_11_26_000001_*`, le SQL compagnon, les routes, le code applicatif. Pas de factory applicative à inventer.

Si tu juges qu'un changement hors migration / factory / tests est indispensable : ARRÊTE-TOI, ne commite pas ce changement, et explique pourquoi dans `/tmp/task_done.md`.

## Interdictions
- Aucun `git push` (le workflow pousse après gitleaks). Aucun `git merge`. Aucun force-push. Aucune poussée vers `main` ou `master`.
- Aucun secret, aucune fausse clé en dur.
- Exclure `node_modules`, `.git`, `dist`, `build`, `vendor`, `.venv` de `rg`/`grep`/`find`. Arrête-toi après deux passes vides.
- Commits `wip:` après chaque sous-étape utile.

## Fin
Écris `/tmp/task_done.md` : fichiers touchés, SHA des commits, ce qui a changé, et si tu t'es arrêté avant une modification hors tests. Ne lance pas PHPUnit sur toute la suite si l'environnement n'est pas prêt ; le workflow CI s'en charge après ton push.
