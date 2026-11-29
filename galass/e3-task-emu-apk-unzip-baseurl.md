# Task — apk-base-url : unzip APK (pas `strings` sur archive) — Papa 08:55

Dépôt **`galass-emu-actions-pub`**. Branche **`cursor/e2e-lot-l5-admin-wire-e410`**.

## Contexte
`strings` sur le fichier APK (zip compressé) rate l’hôte staging → faux FAIL `apk-base-url`.  
**Essai 7 en cours** : si tip Artemis encore en vol, **attendre** ou travailler puis laisser le dispatcher synchroniser ; ne pas casser le run Artemis. Préférer pousser **après** fin essai 7 si le tip bouge pendant l’essai.

## Scope
**UNIQUEMENT** `e2e/lot_flow.sh` (+ `e2e/tests/*` si contrat). Pas d’apps, pas de staging deploy, pas de main, pas d’APK dans artefacts uploadés.

## Correction
Remplacer la recherche `strings "$apk"` par :
1. `mkdir -p "$OUT/apk-unzip/$a"`
2. `unzip -q -o "$apk" -d "$OUT/apk-unzip/$a"` (loguer rc ; FAIL si unzip impossible)
3. Chercher **staging host** (`${BASE#*://}` / `STAGING_HOST`) et **prod** `galassapp.com` dans au minimum :
   - `assets/flutter_assets/kernel_blob.bin`
   - `lib/*/libapp.so`
   - `classes*.dex` (racine ou `*.dex`)
   via `grep -a -F` / `grep -aR` sur le dossier extrait (pas `strings` seul sur le zip).
4. Staging **absent** → FAIL. Prod **présent** → FAIL. Sinon PASS.
5. Garder le dump sous `$OUT/apk-unzip/` pour le diag local ; **ne pas** l’ajouter aux uploads d’artefacts du workflow (ne pas toucher le yml sauf si déjà exclu).

## Vérifs
```bash
bash -n e2e/lot_flow.sh
python3 -m pytest e2e/tests/test_p0_lot.py e2e/tests/test_report.py -q
# + suite e2e/tests si faisable
```
Commit message ex. `fix(e2e): apk-base-url via unzip (anti-strings faux FAIL)`.  
`/tmp/task_done.md` avec SHA. **Pas** lancer Artemis / essai 8.
