# Antenly fr-01 — Build S3.1 (Nix 2026-12-09 17:40 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `ca3fa5421d8e`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche.

## Tranche
**S3.1 — États et couverture horaire** — ancre `tools/inventory/pool.py:513` (épisode de silence) et `migrations/clickhouse/001_init.sql:46` : fenêtres de 10 s, états alive, silent, timeout, offline, unavailable, agrégation horaire.
Preuve : `uv run python -m antenly_api.eval.coverage --window=10s --hourly` (ISC-13) et `uv run pytest api/tests/ingest/test_renewal_gap.py` (ISC-18).
Dépend de : S1.3, S2.2 (déjà livrés).

Si le code est déjà sur la branche : dis-le, rejoue les preuves, coche seulement ce qui est prouvé pour S3.1.
**Ne coche pas ISC-2** (soak 24 h hors tranche). Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S3.2+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC cochées).
