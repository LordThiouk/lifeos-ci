# Revue de code pré-merge : PR #42 `Galass_backend` (`fix/notifications-fr-vehicle`)

## Mission (revue en lecture seule — ne pas modifier le code)
Effectuer une vraie revue complète de la PR #42 (`git diff origin/main...HEAD`) sur `LordThiouk/Galass_backend` avant fusion.

## Points à vérifier obligatoirement
1. **Migration `2026_12_26_000001_translate_notification_templates_fr_and_enable_vehicle.php`** :
   - Idempotence (`updateOrInsert` / `Schema::hasTable` / `Schema::hasColumn`), sécurité sur MySQL prod (compatibilité avec les colonnes réelles `subject`/`subj`, `push_title`, `push_body`, `email_body`, `sms_body`, `push_status`, `email_status`, `sms_status`, `shortcodes`).
   - Les 4 templates chauffeur (`DRIVER_DOCUMENT_APPROVE`, `DRIVER_DOCUMENT_REJECT`, `VEHICLE_VERIFY_APPROVE`, `VEHICLE_VERIFY_REJECT`) sont bien en français, sans faute ni emoji, avec `push_status = 1` et `email_status = 1`.
   - Aucun shortcode `{{...}}` cassé, renommé ou manquant sur tous les templates traduits.
   - Les 10 push de course FR existants (`2026_10_19_000001_upsert_rider_push_templates.php` / `000002`) ne sont pas écrasés ni régressés.
   - Comportement de `down()` : sûr (ne supprime pas par erreur les templates prod existants ?).
2. **`ManageDriversController.php`** : changement propre, sans effet de bord.
3. **Tests** : exécuter réellement `phpunit` sur `DriverNotificationTemplatesFrTest`, `DriverSeparateApprovalTest` et `RidePushTemplatesTest` et rapporter les résultats exacts (nombre de tests, assertions, 0 échec).
4. **Conformité PR** : `CHANGELOG.md` à jour, `docs/CODEMAPS/notifications.md` exact, aucun fichier inutile, aucun secret.

## Livrable
Publier un verdict clair (**PASS** ou **FAIL** avec liste précise des blocages éventuels) en commentaire ou rapport de sortie, sans fusionner la PR.
