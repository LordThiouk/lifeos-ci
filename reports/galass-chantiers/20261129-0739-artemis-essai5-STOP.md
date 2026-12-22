# Artemis essai 5 LOT — STOP 07:39 Africa/Dakar

**Verdict : FAIL / STOP** — pas de relance automatique. Décision Papa.

| Champ | Valeur |
|---|---|
| Run | [46236969860](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46236969860) |
| Tip emu | `0d3c0cb` @ `cursor/e2e-lot-l5-admin-wire-e410` |
| Inputs | lane=b · scenario=lot · rider `feat/lot-w2-rider` · driver `feat/lot-w2-driver` |
| Job `e2e` | **failure** @ 07:38:13Z |
| Step fail | `E2E lot (opencode + API fallback)` |

## Cause exacte (smoke.log)

```
RESULT lot-camera-backend = FAIL (virtualscene not proven (hw='missing' prop='unset' dumpsys=0) — fail-fast)
camera: hw.camera.back='missing' qemu.camera.back='unset' dumpsys_virtualscene_hits=0
```

**Contradictions utiles (pas inventées) :**
- `boot-diag-pre` a **PATCHED** : `hw.camera.back=virtualscene` sur `/home/runner/.android/avd/test.avd/config.ini` (`ANDROID_AVD_HOME=/home/runner/.android/avd`)
- CLI : `-camera-back virtualscene` + `-gpu swangle_indirect`
- `lot_flow.sh` lit `AVD_CFG="${ANDROID_AVD_HOME}/avd/test.avd/config.ini"` → avec cet `ANDROID_AVD_HOME` ça devient `.../avd/avd/...` (**chemin faux**) → `hw='missing'`
- `dumpsys_virtualscene_hits=0` aussi → même avec path corrigé, preuve guest pas établie ici

Fail-fast **avant** L1–L6 / install APK scénario.

## Résultats (harnais)

| Check | Résultat |
|---|---|
| api-preflight | PASS |
| apk-base-url (rider+driver) | PASS |
| emulator-boot | PASS |
| **lot-camera-backend** | **FAIL** (fail-fast) |
| apk-install, L1–L6 caméra/KYC, no-prod-calls | **non exécutés** (nonpass listés) |
| Verdict | `FAIL` · p0=**3/13** · fails=11 · opencode **non appelé** |

Flutter unit (avant APK) : annotation « 367 passed, 4 failed, 2 skipped » — diagnostic goldens, e2e a continué.

## L1–L6 / ISC

| Attendu | Fermé ? |
|---|---|
| ISC-21, 21.1–21.3, 85 | **non** (pas de parcours lot) |
| ISC-21.4 partiel | **non** |
| ISC-22 / 22.1 | **non** (L5 jamais atteint) |
| Captures / planches nouvelles | **aucune** (`staging-e2e-diag-text` vide) |

## Artifacts

| Artifact | Contenu |
|---|---|
| [staging-e2e-smoke-log](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46236969860) | cause ci-dessus |
| staging-e2e-evidence-encrypted | gpg (e2e-out minimal) |
| staging-e2e-diag-text | **absent** (no files) |
| APK | **non uploadés** (inchangé) |

## Attend Papa
1. Cause virtualscene (tip `0d3c0cb` insuffisant au runtime ?) → correctif emu / GO rejeu
2. Billing → smoke `9a6f2e78` (Artemis terminé → fenêtre ouverte)
3. Source APK tip téléphone
