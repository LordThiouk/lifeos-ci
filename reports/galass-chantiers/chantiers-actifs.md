# Papa 10:50 Africa/Dakar

**Verdict :** 0 en vol — prep essai7 **PRÊTE** sur `cursor/essai7-diag-prep-e410` (pas poussée Artemis ; **aucun workflow lancé**). Attente OK Papa.

## Essai 7 (analyse)
- Run `46242935419` voie **b** / `lot` — FAIL : emu mort/gelé au 1er lancement Rider (uiautomator ×39+×218, `sys.boot_completed` jamais en 180 s).
- Cause **non prouvée** (evidence 569 o) — hyp. seulement : virtualscene + `swangle_indirect` sur runner CPU.
- Adresse staging exposée dans artefact public `smoke.log` (masquage GHA ≠ fichiers) — filtre `<STAGING>` préparé ; **suppression artefacts proposée, pas faite**.

## Prep livrée (harnais, branche neuve)
1. Sanitize artefacts → `<STAGING>` avant upload (`sanitize.py --rewrite-file/--rewrite-tree`).
2. Collecte always : logcat all, emu stdout/stderr tee, `emu-crash-*`, dumpsys (continue-on-error).
3. `apk-base-url` via **unzip** (`apk_embed_check.sh`) — test local fake-APK PASS/FAIL OK.
4. Scénario **`camera-diag`** (~10 min) prêt — **pas lancé** (GO Papa requis). Caméra = virtualscene inchangée.

## Artefacts à supprimer (attente OK Papa — RIEN effacé)
| Essai | Run | smoke | evidence |
|---|---|---|---|
| 7 | 46242935419 | `15304583396` | `15304478541` |
| 6 | 46239566363 | `15301709343` | `15302400303` |
| 5 | 46236969860 | `15301540685` | `15300749238` |

## Tips
- Rider **`078bd92`** · Driver **`3f24e4e`** · `fix/extra-repos-full` = `12bc454` (adopt antérieur — frein Papa 10:28)
- Comptes Nix : pilote 900323 / passager 900406 (voie b lot)

## Attente Papa
1. OK suppression artefacts (ids ci-dessus)
2. GO push branche `cursor/essai7-diag-prep-e410` + GO test court `camera-diag` lane b
3. Puis GO essai 8 (lot) — un seul essai à la fois

## Notes
- SOS pause · aucun ISC · **aucun GO Artemis** tant que non dit
