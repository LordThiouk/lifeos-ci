# Antenly annotation — F0 défauts freeze-750 (Nix 2026-12-09 22:50 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `a6b61bf9d3966224df5afe8add90b593a466636c`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut de qualité F0**. Pas de F6, pas de verify, pas de Max.

## Défauts ouverts à corriger (F0 seulement)
1. **A1 ne lit pas freeze-750** — `api/tests/annotation/test_correction_rates.py` (~L571–586) : `test_no_kappa_in_the_sealed_manifest_and_its_report` ne lit que `data/annotation/freeze-v1/`. Étendre la sonde pour couvrir aussi le sceau officiel `data/annotation/freeze-750/` (`manifest.json` + `freeze-report.json`) : 0 motif kappa / inter_annotator / cohen.
2. **Bouchon / défaut DEFAULT review-v1** — `scripts/annotation/agreement.py` : défaut et docstring encore centrés `review-v1` alors que le sceau officiel est `review-750-frozen` / `freeze-750`. Aligner défaut CLI et docs sur le périmètre 750 (ou accepter `--manifest` vers review-750 / freeze-750 de façon claire et testée), sans inventer de kappa.

## Après correctif
Rejoue seulement les cases F0 touchées (A1 et preuves agreement liées). Coche uniquement ce que tu prouves.
**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close, F1–F9 hors F0.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers:lignes, cases rejouées).
