# Antenly annotation — rejeu preuves F1 (Nix 2026-12-09 17:40 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ tête courante.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**. **Un seul job** : rejouer les contrôles de **F1** seulement.

## Cases F1
Satisfies: ISC-1, ISC-2, ISC-3, ISC-38 (anciennement ancrées sur [@b485c5d], décochées — à rejouer).

Commandes (depuis `api/` sauf indication) :
- **ISC-1** : `uv run python -m antenly_api.annotation.audit --check-coverage` (et/ou face ffprobe si audio présent ; sinon documenter la limite)
- **ISC-2** : `uv run pytest tests/annotation/test_segment_bounds.py`
- **ISC-3** : `uv run pytest tests/annotation/test_segment_ids.py`
- **ISC-38** : contrôle de normalisation géométrie (voir Test Strategy / Verification pour la commande exacte sur ce HEAD)

## Obligation
Pour chaque case : rejoue réellement le contrôle sur la tête courante.
- PASS → ISATool tick --evidence (SHA de la tête). Ne recolle pas un SHA sans rejouer.
- FAIL → décocher et expliquer.
Ne touche pas F2+, freeze-750, F6, verify, max. Carry non écrit à la main.

## Interdits
Pas merge, push main, force-push, model=, task.yml ISA.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
`{"status":"pass"}` ou `{"status":"fail"}`
Tableau : case → pass/fail → commande → SHA si recochée.
