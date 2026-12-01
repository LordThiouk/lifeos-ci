# Tâche ISA — Lever les 2 blocages documentaires Backend lot (`ISC-75` et `ISC-80..84`)

**Cible** : `Galass_backend@integration/ms-lot-20261129`
**ISA** : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`
**Règle absolue** :
- Aucun code modifié, aucun test modifié, aucun push/merge/gh/ssh.
- Toutes les écritures sur l'ISA passent **uniquement** par `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts` (jamais d'édition directe du fichier `ISA.md`).
- Commite sur la branche courante et écris un résumé factuel dans `/tmp/task_done.md`.

## 1. Correctif `ISC-75` (aligner la preuve sur la branche d'intégration Rider)
Le commit `3a3731e` est présent dans `Galass_Rider@integration/rider-ms-lot-20261129` (ancêtre de HEAD, 418 commits derrière) et pas encore sur `main` (aucun merge `main` avant clôture FullRun + OK Papa).
- Utilise `ISATool.ts replace` sur `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` pour remplacer la ligne `ISC-75` :
  - `est sur le \`main\` du Rider. [app: Rider · classe: correctif dû · preuve: git branch --contains + flutter test ISC-F4-8]`
  - par : `est inclus dans la branche d'intégration Rider \`integration/rider-ms-lot-20261129\` (avant merge main après clôture FullRun). [app: Rider · classe: correctif dû · preuve: ancêtre de integration/rider-ms-lot-20261129 (compare behind=418, ahead=0) + flutter test ISC-F4-8]`
- Utilise `ISATool.ts tick --isc ISC-75` pour mettre à jour la preuve de vérification avec : `3a3731e inclus dans Galass_Rider@integration/rider-ms-lot-20261129 (ahead=0, behind=418) ; aperçu tarif multi-stop ; flutter test ISC-F4-8 vert ; merge main différé après clôture FullRun`.

## 2. Correctif `ISC-80`, `ISC-81`, `ISC-82`, `ISC-83`, `ISC-83.2`, `ISC-84` (aligner le champ `preuve:` sur la décision Papa du 30/11)
Selon la décision de Papa du 30/11/2026 (déjà consignée ligne 935 de l'ISA : preuves émulateur assouplies au profit des tests verts au SHA d'intégration / enfants), utilise `ISATool.ts replace` pour mettre à jour uniquement le champ `preuve:` des 6 lignes cochées :
- `ISC-80` : remplacer `preuve: émulateur : \`adb reboot\` puis \`adb install -r\`, état en ligne via API` par `preuve: tests Driver verts 38/38 au SHA 97c1e1b + verdict OBSOLÈTE (tick enfant Driver e9251cb, décision Papa 30/11)`
- `ISC-81` : remplacer `preuve: capture + logcat : temps restant à t0 vs \`offer_timeout\`` par `preuve: tests Driver verts 38/38 au SHA 97c1e1b + verdict OBSOLÈTE (tick enfant Driver e9251cb, décision Papa 30/11)`
- `ISC-82` : remplacer `preuve: e2e : un dispatch → 1 surface, logcat` par `preuve: tests Driver verts 38/38 au SHA 97c1e1b + verdict OBSOLÈTE (tick enfant Driver e9251cb, décision Papa 30/11)`
- `ISC-83` : remplacer `preuve: e2e : 20 allers-retours, logcat sans FATAL` par `preuve: tests Rider verts + verdict OBSOLÈTE (tick enfant Rider 5913727, décision Papa 30/11)`
- `ISC-83.2` : remplacer `preuve: capture e2e après \`noDriver\`` par `preuve: tests Rider verts + verdict OBSOLÈTE (tick enfant Rider 5913727, décision Papa 30/11)`
- `ISC-84` : remplacer `preuve: e2e horodaté : événement serveur vs affichage` par `preuve: tests Rider verts + verdict OBSOLÈTE (tick enfant Rider 5913727, décision Papa 30/11)`

## 3. Contrôle final obligatoire (préflight `verify` + carry)
Après tes écritures `ISATool.ts`, lance :
`bun ../lifeos/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --phase verify`
- Si `scope_fp` a changé à cause des `replace` ci-dessus, re-signe proprement `fullrun-carry.json` (étapes 1..4) avec `FullRunCarry.ts` / `merge-signed-carry.sh` en gardant la clé `$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key`, puis re-vérifie que `FullRunPreflight.ts --phase verify` rend bien **exit 0**.
- Commite tous les changements (`ISA.md` + `fullrun-carry.json` si mis à jour) et écris `/tmp/task_done.md`.
