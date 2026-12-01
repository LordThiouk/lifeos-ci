# Build fix — Corriger ISC-61 (vrai build Android Gradle), ISC-70 (Info.plist FR) et hygiène ISA sur Galass_Driver

## Objectif
L'audit Forge (`46708776347`) sur `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` a relevé :
1. **ISC-61 (BLOCKER)** : la preuve citée (`45944794540`) est un run orchestrateur `lifeos-ci`, pas un vrai build Android Gradle.
2. **ISC-70 (mineur)** : `NSMicrophoneUsageDescription` dans `ios/Runner/Info.plist` est encore en anglais alors que le seuil exige « 0 description anglaise ».
3. **Compteur ISA** : `progress: 27/27` gonflé par une case dans `Remaining Work` alors que `CheckCompleteness --json` compte `26/26`.

## Travail à faire (strictement borné)
1. **ISC-70** : Traduis `NSMicrophoneUsageDescription` (et toute autre `*UsageDescription` encore en anglais) dans `ios/Runner/Info.plist` en français naturel, cohérent avec les autres descriptions `NSLocation*`. Vérifie par `grep` qu'il reste 0 description anglaise.
2. **ISC-61** : Vérifie `-Xmx4G` dans `android/gradle.properties`, puis exécute un vrai build Android (`flutter build apk --debug`, ou si le SDK Android manque sur ce runner, explique-le clairement dans `task_done.md` et lance `flutter test test/config/gradle_jvmargs_test.dart` + vérifie si Android SDK / `ANDROID_HOME` est présent). Capture la sortie exacte (taille APK, durée, code retour 0).
3. **ISA** : Utilise **uniquement** `ISATool.ts` (avec `ISA_STAMP_KEY` déjà dans l'environnement CI, jamais d'édition brute de l'ISA qui casserait la signature) pour :
   - mettre à jour la preuve de `ISC-61` avec le vrai build Android (ou noter le résultat exact) et de `ISC-70` (0 description anglaise dans `Info.plist`) ;
   - aligner le compteur / `Remaining Work` si une case parasite gonfle `progress` à 27/27 au lieu de 26/26 ;
   - re-signer le carry FullRun pour que `start_step=verify` reste ouvert.
4. Lance `flutter analyze` (0 erreur) et `flutter test` (tous verts).
5. Vérifie `gitleaks` (0 secret), commite et pousse sur la branche courante (`integration/driver-ms-lot-20261129`, jamais `main`).
6. Écris `/tmp/task_done.md` avec en 1re ligne exacte `{"status":"pass"}` (ou `{"status":"fail"}`), suivi du SHA poussé, de la preuve exacte de build APK / `Info.plist` / `flutter test` / `CheckCompleteness --json`.
