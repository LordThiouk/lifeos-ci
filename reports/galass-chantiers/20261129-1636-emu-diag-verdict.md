# Artemis emu-diag — VERDICT 16:36 Africa/Dakar

## Verdict : **PASS — `DIAG EMU_SURVIVED`** (`gpu=swiftshader_indirect`)

| Champ | Valeur |
|---|---|
| Run | [46282514161](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46282514161) |
| Tip | `ac3dbf5` (`claude/emu-diag-20261129`) |
| Conclusion GH | **success** |
| Durée totale | ~24 min (16:10 → 16:34) |
| Step ému | 16:28:31 → 16:33:51 (~5m20) |
| Relance | **aucune** (GO Papa 1 seul run) |

## Preuve diag (evidence déchiffrée, 2,06 Mo)

`verdict.txt` / `timeline.txt` :

- Install Rider OK · lancé 16:30:15
- Survie carte **180 s** : ticks 15→180s, `emu=vivant`, `rider_pid=3700` stable
- Ouverture caméra (`IMAGE_CAPTURE` / virtualscene) puis **survie après ouverture**
- Fin : `DIAG EMU_SURVIVED gpu=swiftshader_indirect`

Host (`host-state.txt` @ 16:33:48Z) :

- `adb_state=device`
- qemu `-gpu swiftshader_indirect` encore up
- MemAvailable ~7,5 GiB / 16 GiB · load ~10
- Section noyau OOM/segfault : **vide**
- Crashpad DB : **vide** (new/pending/completed)

Logcat :

- SIGSEGV / SIGABRT / Fatal signal : **0**
- `freezing` ×95 = AM cache (gms, chrome, permissioncontroller…) — **pas** Rider/qemu
- Rider pid 3700 vivant jusqu’à ouverture Camera2 (passé en background, attendu)

Artefacts GH :

- `staging-e2e-evidence-encrypted` 2 061 993 B — OK
- `staging-e2e-diag-text` : **absent** (step OK mais pas d’upload séparé ; contenu dans evidence)
- `staging-e2e-smoke-log` 4 391 B archive / 40 167 B log

## Alerte smoke (hors verdict ému)

`smoke.log` **ne contient pas** le timeline diag. Contenu = traces UI lot (stops / `complete-stop`) avec **13** `http(s)://` → hôte staging (**fuite** ; masqué `<STAGING>` ici). 0 IPv4 littérale. Probable pollution / masquage incomplet du smoke en mode diag — **à traiter par Papa / Claude**, pas corrigé ici.

## Comparaison rapide vs essai 8

| | Essai 8 (lot) | emu-diag |
|---|---|---|
| GPU | swangle (défaut lot) | **swiftshader_indirect** |
| Survie L1 caméra | gel / INCONCLUSIVE | **SURVIVED** |
| Evidence | 25 Mo | 2 Mo (diag court) |
| Crash DB | vide | vide |

## Suite (attente Papa)

- Pas de relance auto.
- Décision : essai 9 lot avec `gpu=swiftshader_indirect` ? suppression artefacts 5–7 ? fix smoke leak diag ?
