# Antenly annotation — F0-A1 freeze-750 redo (Nix 2026-12-10 02:45 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `e8d1c82a6d3ab64da0f3eeb2630a42c2ab4c0c85`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut : A1**. Pas d'agreement.py DEFAULT, pas de F6, pas de verify.

## Contexte garde (ne pas rejouer F0-A1 « tel quel »)
Un run précédent a modifié `api/tests/annotation/test_correction_rates.py` (commit local `0764f5d4`, **jamais poussé**). FullRunBuildGuard a alors marqué **ISC-11, ISC-12, ISC-13, ISC-15, ISC-31, ISC-49** périmées : leurs preuves / outils citent ce même fichier — péremption **vraie**, pas un faux positif. Sur la tête actuelle ces cases ne sont plus stale (le diff A1 n'est pas sur la branche). Tu repars de la tête `e8d1c82a` et tu refais **seulement A1**.

## Correctif A1
`api/tests/annotation/test_correction_rates.py` ~L580 : `test_no_kappa_in_the_sealed_manifest_and_its_report` lit seulement `data/annotation/freeze-v1/`.
Faire lire aussi le sceau officiel `data/annotation/freeze-750/` (`manifest.json` + `freeze-report.json`) : 0 motif kappa / inter_annotator / cohen.

## Après le commit A1 — rejeu obligé (une par une)
Le fichier touché périme à nouveau ISC-11, 12, 13, 15, 31, 49. **Rejoue et recocher via `ISATool tick --evidence` uniquement ces six**, une par une, dans cet ordre : ISC-11 → ISC-12 → ISC-13 → ISC-15 → ISC-31 → ISC-49 (probes Test Strategy / Verification déjà ancrées sur `test_correction_rates.py`). Puis coche A1 / F0 si la preuve no_kappa passe.

**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA. Ne relance pas Max F9. Pas de revue.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close, F6.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, L580 freeze-750, six ISC rejouées).
