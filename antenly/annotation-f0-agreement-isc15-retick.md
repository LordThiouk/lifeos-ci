# Antenly annotation — rejeu ISC-15 après DEFAULT review-750 (Nix 2026-12-10 03:15 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `b68a805d306f4608632c80f6e029435eca0a8515`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Aucun code produit**. Un seul objectif.

## Contexte
Le défaut `scripts/annotation/agreement.py` L42–43 → `review-750` est **déjà sur la tête** (wip autosave). Le carry a échoué : FullRunBuildGuard stale **ISC-15 uniquement**.

## À faire
1. Vérifier que `agreement.REVIEW_DIR` / `DEFAULT_MANIFEST` pointent bien `review-750`.
2. Rejouer la preuve ISC-15 (pytest / lecture artefact selon Test Strategy).
3. Recocher **ISC-15 seulement** via `ISATool tick --evidence`.
4. Si la garde signale d'autres stale liées à `agreement.py`, les rejouer une par une — rien d'autre.

**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA. Pas de revue.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Max F9, close, ISC-26.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, ISC-15).
