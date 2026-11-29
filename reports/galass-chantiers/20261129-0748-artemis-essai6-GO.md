# Artemis essai 6 — GO 07:48 Africa/Dakar

**Verdict :** harnais corrigé + **1 run** lancé. Essai 5 traité (bug path, pas apps).

## T1 — Harnais
| | |
|---|---|
| Branche | `cursor/e2e-lot-l5-admin-wire-e410` |
| SHA | **`bc563a0`** (`fix(e2e): lot_flow camera proof — AVD_CFG sans double /avd, dumpsys info`) |
| Fix | `AVD_CFG=$ANDROID_AVD_HOME/test.avd/config.ini` ; preuve = config.ini **et** CLI `-camera-back virtualscene` ; dumpsys **info only** ; `ls -la` si config absente |

## T2 — 4 Flutter fails (essai 5)
**Rider** `feat/lot-w2-rider` @ `cc65dbc` — fichier `test/goldens/rider/rider_ride_sheet_golden_test.dart` :

| # | Test | Golden PNG | Diff |
|---|---|---|---|
| 1 | `golden rider_running_single_stop` | `course_en_cours_simple.png` | 21.04% |
| 2 | `golden rider_completed` | `course_terminee.png` | 4.55% |
| 3 | `golden F4-27 — 2 arrêts` | `course_en_cours_f427_2_arrets.png` | 24.83% |
| 4 | `golden F4-27 — 3 arrêts` | `course_en_cours_f427_3_arrets.png` | 25.36% |

Workflow : `cause=f4_27_running_sheet_vs_frozen_goldens` — **e2e P0 continue, jamais regen**.  
**Déjà avant essai 5 :** run [46160561262](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46160561262) (28/11 15:38Z, même `feat/lot-w2-rider`) — **mêmes 4 PNG, mêmes %**. Driver : pas ces 4 fails.

## T3 — Essai 6

Run : [46239566363](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46239566363)
| | |
|---|---|
| Tip emu | `bc563a0` |
| Inputs | lane=b · lot · rider `feat/lot-w2-rider` · driver `feat/lot-w2-driver` · staging tip `9a6f2e78` (inchangé, pas de deploy) |
| Preflight | aucun Artemis/deploy en vol |

Si échec → STOP (pas de relance auto).
