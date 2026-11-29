# Task — Harnais `lot_flow.sh` : 6 corrections (Papa GO 08:18 essai 7)

Dépôt **`galass-emu-actions-pub`**. Branche **`cursor/e2e-lot-l5-admin-wire-e410`** (tip attendu au départ : `bc563a0`).

## Interdits
- Toucher **UNIQUEMENT** `e2e/lot_flow.sh` et, si nécessaire, `e2e/tests/*` (contrats harnais).
- **Pas** d’apps Rider/Driver, pas de staging deploy, pas de `main`, pas de merge PR, pas de prod, **pas d’APK dans les artefacts**.
- **Ne pas** changer les SHA apps de l’essai (rider `cc65dbc`, driver `42a298f`, staging tip `9a6f2e78`).
- **Pas** de coche ISC. SOS en pause.
- Ne pas annuler d’autres jobs (intégrations Rider/Driver lifeos-ci).

## Contexte
Essais 5–6 stoppés au contrôle caméra avant L1. L1–L6 n’ont jamais tourné. Corriger le harnais puis laisser Artemis (job séparé) jouer L1–L6.

## Correction 5 — lecture seule `e2e/report.py` (ne pas casser)
Règle déjà en place : **worst-wins** `FAIL > SKIP > WARN > PASS` (`RANK`, `aggregate`, `_upsert`).  
→ **Ne modifie PAS `report.py`** sauf si un test prouve le contraire. Documente dans `/tmp/task_done.md` : « FAIL gagne déjà ».

## Corrections dans `e2e/lot_flow.sh` (ordre)

### 1) Preuve caméra (~l.206–232)
- **PASS** (ou non-blocage) basé sur `config.ini` : `hw.camera.back=virtualscene`.
- Ligne de commande = **INFORMATIVE** seulement : chercher dans `ps -ww -eo args=` les process **`qemu-system`** (pas `emulator`), logger le snippet, **sans bloquer**.
- **Seul** `hw.camera.back=none` (ou CLI `none` si vraiment vu) → `mark … FAIL` + **exit 1** (STOP).
- Si hw=`virtualscene` mais CLI missing/autre : **NE PAS fail-fast** — marquer WARN ou PASS informatif, **continuer L1–L6**.
- Retirer le `exit 1` « virtualscene not proven … fail-fast ».

### 2) Après chaque `revoke_camera` (Rider L2, Driver L4)
`pm revoke` ferme l’app. Après revoke :
1. `launch` + `wait_fg`
2. renaviguer (mêmes `try_tap` Profil / photo)
3. puis seulement taper « Prendre une photo » / Deny et `cap`

### 3) Contrôle URL APK (~l.155)
- Ne plus pipeliner `strings | grep -q` sous `pipefail`.
- Capturer `strings` dans une variable **ou** un fichier, puis `grep` dessus.
- Staging host **absent** → **FAIL** (supprimer le repli « APK présent = PASS »).
- Host **prod** (`galassapp.com` ou équivalent prod connu du garde) **présent** → **FAIL**.

### 4) `logcat_has_fatal` (~l.143, usages L1/L2/L4)
- Au **début de chaque étape** (L1, L2, L3*, L4, …), noter offset (taille fichier ou nb lignes) de `$LOG_FILE`.
- Ne scanner que les lignes **après** cet offset.
- Un FATAL L1 ne doit **pas** faire échouer L2.

### 5) PASS puis FAIL
Confirmé côté `report.py` (worst-wins). Si le script marque PASS puis FAIL sur le même point, FAIL doit rester. Rien à changer dans `report.py` si c’est déjà le cas.

### 6) Chemins absolus
- Résoudre `SCRIPT_DIR` / repo root une fois.
- Appeler `e2e/logcheck.sh` et `e2e/report.py` via **chemins absolus** (depuis le dossier du script), jamais relatifs fragiles.

### Bonus harnais
- Le run **ne s’arrête plus** sur preuve caméra (sauf `none` ou boot émulateur raté). Il joue **L1→L6** et note les échecs.
- **Ne pas jeter** la sortie `adb install` : logger stdout/stderr dans le log (pas `>/dev/null`).

## Vérifications obligatoires (coller sorties dans `/tmp/task_done.md`)
```bash
bash -n e2e/lot_flow.sh
python3 -m pytest e2e/tests/ -q
# au minimum : test_p0_lot.py::test_p0_lot_matches_lot_flow + test_report.py
```
Tout vert avant push.

## Livraison
1. Commit sur `cursor/e2e-lot-l5-admin-wire-e410` uniquement (message clair, ex. `fix(e2e): lot_flow 6 corrections Papa 08:18 essai7`).
2. **Push** cette branche (le démon WIP / root du runner doit pousser si opencode bloque `git push`).
3. `/tmp/task_done.md` : SHA tip, liste diffs fichiers, sorties `bash -n` + pytest, note report.py FAIL-wins.
4. **Ne lance PAS** Artemis toi-même — le dispatcher lance l’essai 7 après ton PASS.
