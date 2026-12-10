# Antenly fr-01 — rejeu ISC-7 seul (Nix 2026-12-10 14:25 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (tip courant après S4.2 s’il a atterri).
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. **Uniquement** rejouer ISC-7 après un éventuel changement de `scripts/capture.sh`.

## Preuve ISC-7
- `ffprobe -v error -select_streams a:0 -show_streams <tap>` → 8000 Hz, 1 canal, s16le.
- `uv run pytest api/tests/ingest/test_capture_tap.py` (ou chemin réel du tip).

Puis `ISATool tick --evidence` pour ISC-7 seulement. Ne touche à aucune autre case. Pas de verify. Pas d’ISC-2.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis SHA, preuve ISC-7, ISC-2 `[ ]`.
