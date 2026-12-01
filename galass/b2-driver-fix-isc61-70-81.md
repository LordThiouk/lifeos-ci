# Build fix — Finaliser ISC-61, ISC-70, ISC-81 et hygiène ISA sur Galass_Driver

## Contexte
Un premier run (`b1-driver-fix-isc61-70`) a déjà édité `ios/Runner/Info.plist` (`a71fa1a`), puis a été coupé par le watchdog 180 s pendant le build Gradle silencieux.
Entre-temps, le backend `LordThiouk/Galass_backend@1076336e` (PR #20, run `lifeos-ci` `46713165473` VERT) expose maintenant `offer_timeout` dans `DriverController.php` avec `DriverOfferTimeoutTest.php` (7 assertions, suite complète 2387 assertions, 0 échec).

## Travail à faire (strictement borné, SANS silence > 60 s)
1. **ISC-70** : Vérifie `ios/Runner/Info.plist` (`grep -n -A1 UsageDescription ios/Runner/Info.plist`) : confirme 0 description en anglais (traduis si besoin).
2. **ISC-61** : Vérifie `-Xmx4G` dans `android/gradle.properties`. Installe Flutter 3.44.8 hors dépôt (`/tmp/fm/flutter`) si absent, puis lance un vrai build Android **avec sortie continue** pour ne JAMAIS déclencher le watchdog 180 s :
   `flutter build apk --debug --verbose 2>&1 | tee /tmp/apk_build.log | awk 'NR%40==1 {print; fflush()}' ; echo "EXIT=${PIPESTATUS[0]}"`
   (Si Android SDK / `ANDROID_HOME` manque, vérifie `env | grep -i android` et note-le clairement). Capture taille de l'APK créé (`ls -lh build/app/outputs/flutter-apk/app-debug.apk`).
3. **ISC-81** : Met à jour la preuve de `ISC-81` dans `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` via `ISATool.ts` (avec `ISA_STAMP_KEY` en env CI) pour référencer le commit backend `LordThiouk/Galass_backend@1076336e` (`DriverController.php` + `DriverOfferTimeoutTest.php`, run `46713165473` VERT) en complément de `offer_countdown_test` 14/14.
4. **ISA** : Toujours via `ISATool.ts` uniquement :
   - mets à jour `ISC-61` avec la preuve du vrai build APK ci-dessus et `ISC-70` avec `Info.plist` FR ;
   - corrige la case parasite dans `Remaining Work` pour que `progress` et `CheckCompleteness --json` concordent (`26/26`, `status: pass`) ;
   - re-signe le carry FullRun pour que `start_step=verify` soit ouvert (0 claim hors périmètre gelé).
5. Lance `flutter analyze` (0 erreur) et `flutter test` (tous verts) + `gitleaks` (0 fuite). Commite (en nettoyant/remplaçant le message WIP si besoin, sans force-push) et pousse sur `integration/driver-ms-lot-20261129` (jamais `main`).
6. Écris `/tmp/task_done.md` avec en 1re ligne exacte `{"status":"pass"}` (ou `{"status":"fail"}`), suivi du SHA poussé et des preuves exactes.
