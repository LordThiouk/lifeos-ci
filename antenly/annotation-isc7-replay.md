# Antenly annotation — rejeu ISC-7 seul (Nix 2026-12-10 15:20 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` (tip **après** atterrissage de la sonde A3).
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Uniquement** rejouer ISC-7 après le changement de `test_sampling.py`.

## Preuve ISC-7
```bash
cd api && uv run pytest tests/annotation/test_sampling.py -k same_seed
```
Puis `ISATool tick --evidence` pour ISC-7 seulement. Ne touche à aucune autre case (pas A3, pas ISC-6/10/32/43/47). Pas de verify.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis SHA, preuve ISC-7, A3 inchangé.
