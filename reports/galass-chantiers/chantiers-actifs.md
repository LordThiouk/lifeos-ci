# Papa 12:03 Africa/Dakar

**Verdict :** Artemis **essai 8 FAIL** — harnais `277060b` OK (apk unzip PASS, L5 HTTP 200, evidence 25 Mo) ; émulateur gelé à L1 caméra (cause **non prouvée**). Pas de relance.

## Clos
| Chantier | Run | Conclusion |
|---|---|---|
| Artemis essai8 b/lot | [46254584743](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46254584743) | **FAIL** — rapport `20261129-1203-essai8-verdict.md` |

## Faits clés
- apk-base-url rider/driver **PASS** ; L5 pending/approve **HTTP 200** (plus de 404)
- Evidence **25.7 Mo** (vs 569 o essai7) ; OUT=`e2e-out-b-lot`
- Gel @ **11:19:28Z** L1 ; MemAvailable ~15 Go ; pas de SIGSEGV/OOM dans logs
- Timer `poll-essai8-artemis` **désinscrit**

## Attente Papa
- GO suite (variante / camera-diag / essai 9) — un seul à la fois
- OK suppression artefacts essais 5–7 (ids rapport 10:50)

## Tips
- Rider `078bd92` · Driver `3f24e4e` · rescue `12bc454`
