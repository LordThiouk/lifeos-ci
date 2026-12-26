# Tâche : Migration FR complète des notifications + activation validation véhicule (`Galass_backend`)

## Contexte
Sur `LordThiouk/Galass_backend` (branche `fix/notifications-fr-vehicle`), deux problèmes ont été remontés en production par Papa :
1. Les notifications envoyées par Galass (`notification_templates` en base) sont encore en anglais (seuls les 10 push de course ont été traduits en français par `core/database/migrations/2026_10_19_000001_upsert_rider_push_templates.php` et `000002`).
2. Dans `core/app/Http/Controllers/Admin/ManageDriversController.php`, la validation des documents (`verificationApprove` → `DRIVER_DOCUMENT_APPROVE`) envoie une notification, mais la validation du véhicule (`vehicleApprove` → `VEHICLE_VERIFY_APPROVE`, et `vehicleReject` → `VEHICLE_VERIFY_REJECT`) n'en envoie pas car le template en base `notification_templates` est absent ou désactivé (`push_status = 0` / `email_status = 0`) et `NotifyProcess::getMessage()` retourne silencieusement `false`.

## Objectifs
1. **Recenser tous les `act` de notification** utilisés dans le codebase `core/app/` (notamment `notify(..., '<ACT>', ...)`), y compris les 4 templates chauffeur :
   - `DRIVER_DOCUMENT_APPROVE`
   - `DRIVER_DOCUMENT_REJECT`
   - `VEHICLE_VERIFY_APPROVE`
   - `VEHICLE_VERIFY_REJECT`
   ainsi que tous les autres templates OvoRide / Galass (vérification email/SMS, mot de passe, dépôts, retraits, tickets support, compte, etc.), **sans écraser ni régresser les 10 push de course déjà traduits en français** dans `2026_10_19_000001_upsert_rider_push_templates.php` / `000002`.
2. **Créer une migration Laravel idempotente** dans `core/database/migrations/` (ex. `2026_12_26_000001_translate_notification_templates_fr_and_enable_vehicle.php`) qui :
   - Vérifie l'existence de la table `notification_templates` et des colonnes disponibles (`Schema::hasTable` / `Schema::hasColumn`, comme la migration `2026_10_19_000001_upsert_rider_push_templates.php`, car les colonnes `subject`/`subj`/`push_title`/`push_body`/`email_body`/`sms_body`/`push_status`/`email_status`/`sms_status` peuvent varier entre prod et sqlite test).
   - Effectue un `updateOrInsert` sur les 4 templates chauffeur (`DRIVER_DOCUMENT_APPROVE`, `DRIVER_DOCUMENT_REJECT`, `VEHICLE_VERIFY_APPROVE`, `VEHICLE_VERIFY_REJECT`) avec des textes clairs en **français** (sans fautes, sans emojis, shortcodes préservés) et **active `push_status = 1` et `email_status = 1`** (ou cohérent avec `DRIVER_DOCUMENT_APPROVE` pour que la validation/rejet véhicule envoie exactement les mêmes canaux que la validation/rejet documents).
   - Met à jour en **français** (sujet, `email_body`, `sms_body`, `push_title`, `push_body`) tous les autres templates `notification_templates` utilisés dans le codebase en préservant strictement tous les shortcodes `{{...}}` existants et sans casser les 10 push de course déjà traduits.
   - Ne modifie pas `push_status`/`email_status`/`sms_status` des autres templates sauf si nécessaire (les 4 templates chauffeur doivent explicitement avoir `push_status = 1` et `email_status = 1`).
3. **Vérifier `ManageDriversController.php`** : confirmer que `vehicleApprove`, `vehicleReject`, `verificationApprove`, `verificationReject` appellent bien `notify(...)` avec les bons noms d'act (et corriger `vehicleReject` si `Driver::find($id)` au lieu de `findOrFail($id)` pose souci).

## Règles obligatoires (TDD strict + 3 éléments PR)
1. **TDD strict** :
   - Commence par écrire un test Feature ciblé (ex. `core/tests/Feature/Admin/DriverNotificationTemplatesFrTest.php`) qui vérifie :
     - que la migration crée/met à jour `DRIVER_DOCUMENT_APPROVE`, `DRIVER_DOCUMENT_REJECT`, `VEHICLE_VERIFY_APPROVE`, `VEHICLE_VERIFY_REJECT` en français avec `push_status = 1` et `email_status = 1` ;
     - que `vehicleApprove` et `verificationApprove` déclenchent bien la résolution d'un template actif et en français (et non `false`) ;
     - que les autres templates traduits sont en français et conservent leurs shortcodes `{{...}}` ;
     - que les 10 push de course FR existants ne sont pas cassés.
   - Lance `phpunit` **avant** d'écrire la migration pour prouver le **test ROUGE** (note la sortie dans le rapport).
   - Écris ensuite la migration (et éventuel fix contrôleur), puis relance `phpunit` pour prouver le **test VERT**, ainsi que `DriverSeparateApprovalTest` et `RidePushTemplatesTest` (tous les tests doivent passer).
2. **`CHANGELOG.md`** : ajouter une ligne claire (quoi, pourquoi, référence à la PR).
3. **`docs/CODEMAPS/notifications.md`** : créer ou mettre à jour le fichier codemap documentant la table `notification_templates`, les `act` chauffeur (documents + véhicule) et la politique de traduction FR par migration.
4. **Ouvrir une PR propre** sur `LordThiouk/Galass_backend` (`fix/notifications-fr-vehicle` → `main`), sans fusionner, sans laisser de fichiers temporaires ni de secrets.
