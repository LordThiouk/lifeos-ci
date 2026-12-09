# Antenly fr-01 — Build S2.3 (Nix 2026-12-09 16:40 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `38c10a73ec5a`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche.

## Tranche
**S2.3 (V2 — TV HLS son seulement)** — ancre `tools/inventory/probe.py:306` (`build_ffmpeg_cmd`) : TV HLS son seulement, variante la plus basse, bascule si les segments arrivent en retard.
Preuve : `uv run pytest api/tests/ingest/test_hls.py` (ISC-11) et ISC-2. Dépend de : S2.2 (déjà signée).

Si le code est déjà sur la branche : dis-le, rejoue les preuves, coche seulement ce qui est prouvé pour S2.3.
Ne recolle pas une date. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S3+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC cochées).
