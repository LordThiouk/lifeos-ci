# Artemis essai 6 — STOP 08:08 Africa/Dakar

**Verdict : FAIL / STOP** — pas de relance. Décision Papa.

| | |
|---|---|
| Run | [46239566363](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46239566363) |
| Tip emu | `bc563a0` |
| Step | `E2E lot` **failure** |

## Cause exacte

```
camera: AVD_CFG='/home/runner/.android/avd/test.avd/config.ini'
camera: emu_args_snippet=''
camera: hw.camera.back='virtualscene' cli_camera_back='missing' …
RESULT lot-camera-backend = FAIL (virtualscene not proven (hw='virtualscene' cli='missing') — fail-fast)
```

| Fix essai 5 | Essai 6 |
|---|---|
| AVD_CFG path | **OK** — `hw=virtualscene` lu |
| Preuve CLI `-camera-back` | **KO** — `ps` ne voit pas le process `emulator` (`emu_args_snippet=''`) → `cli=missing` |

L1–L6 **non joués** (p0 3/13). ISC 21/22/85 **non fermés**. Captures absentes. APK non uploadés.

## Attend Papa
Correctif preuve CLI (ex. lire cmdline `qemu-system*` / fichier options runner) + GO essai 7.  
Task intégration Rider [46240818500](https://github.com/LordThiouk/lifeos-ci/actions/runs/46240818500) **continue** (autre branche).
