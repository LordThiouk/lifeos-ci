# Antenly annotation — F0-A1 freeze-750 (Nix 2026-12-10 00:00 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `a6b61bf9d3966224df5afe8add90b593a466636c`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut : A1**. Pas d'agreement.py DEFAULT, pas de F6, pas de verify.

## Correctif
`api/tests/annotation/test_correction_rates.py` ~L580 : `test_no_kappa_in_the_sealed_manifest_and_its_report` lit seulement `data/annotation/freeze-v1/`.
Faire lire aussi le sceau officiel `data/annotation/freeze-750/` (`manifest.json` + `freeze-report.json`) : 0 motif kappa / inter_annotator / cohen.

**Hors scope** : `scripts/annotation/agreement.py` DEFAULT review-v1 (job F0-agreement plus tard).

## Après correctif
Rejoue seulement les cases F0 / A1 touchées. Coche uniquement ce que tu prouves.
**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close, F6.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers:lignes, cases rejouées).
