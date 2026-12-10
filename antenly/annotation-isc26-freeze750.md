# Antenly annotation — ISC-26 bridge freeze-750 (Nix 2026-12-10 03:15 Dakar, relance)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `11df7beccf3baa86ab3e47867dc2438521e50fdb`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul objectif : ISC-26**. Pas de F0, pas de F6, pas de verify.

## Prérequis (déjà sur la tête)
- `scripts/annotation/agreement.py` L42–43 → `review-750`
- ISC-15 recochée
Ne les refais pas.

## Correctif
`api/tests/annotation/test_manifest_contract.py` charge encore `data/annotation/freeze-v1/manifest.json` (L24).
Aligner sur **`data/annotation/freeze-750/manifest.json`** (`review-750-frozen`) : 0 erreur, 6 classes, 11 types au contrat, N=750.
Faire passer `uv run pytest api/tests/annotation/test_manifest_contract.py`.

## Ordre strict (sinon BuildGuard stale)
1. Modifier le code / le test.
2. Relancer la preuve jusqu'à vert.
3. **Ensuite seulement** : `ISATool tick --evidence` pour **ISC-26 uniquement**.
4. Ne plus toucher aucun fichier après le tick.
5. `/tmp/task_done.md` avec `{"status":"pass"}`.

**Ne coche pas** ISC-6, ISC-10, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA. Pas de revue.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Max F9, close.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.
