# Tâche ISA — Lever les 2 blocages documentaires Driver lot (`ISC-61` et `ISC-22`)

**Cible** : `Galass_Driver@integration/driver-ms-lot-20261129`
**ISA** : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`
**Règle absolue** :
- Aucun code modifié, aucun test modifié, aucun push/merge/gh/ssh.
- Toutes les écritures sur l'ISA passent **uniquement** par `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts` (jamais d'édition directe du fichier `ISA.md`).
- Commite sur la branche courante et écris un résumé factuel dans `/tmp/task_done.md`.

## 1. Correctif `ISC-61` (consigner l'ID et la conclusion du run CI vérifié)
- Utilise `ISATool.ts tick --isc ISC-61` sur `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` avec comme preuve :
  `android/gradle.properties -Xmx4G -XX:MaxMetaspaceSize=1G + test unitaire vert ; conclusion du run CI confirmée : lifeos-ci run 45944794540 = success (head_sha 135e7948efc3)`

## 2. Correctif `ISC-22` (consigner le verdict PROUVÉ dans `## Decisions`)
- Utilise `ISATool.ts append --section Decisions` (ou la sous-commande d'ajout de décision de `ISATool.ts`) sur `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` pour ajouter :
  `- **2026-12-01 — ISC-22 / ISC-22.1 : VERDICT PROUVÉ (reporté dans Decisions depuis Verification et evidence/j3j5-20261130).** Écran d'inscription KYC en attente identifié côté Driver ; preuve appareil/Artemis runs 46348696803 et 46366529428 (J5-ISC-22.txt et J5-ISC-22.1.txt, VERDICT: PROUVÉ) + flutter test test/presentation/kyc/driver_kyc_pending_refresh_test.dart 8/8 PASS au HEAD.`

## 3. Contrôle final obligatoire (préflight `verify`)
Après tes écritures `ISATool.ts`, lance :
`bun ../lifeos/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --phase verify`
Vérifie qu'il rend **exit 0** (et ne touche pas à `fullrun-carry.json` si le préflight est déjà vert).
Commite le changement sur la branche courante et écris `/tmp/task_done.md`.
