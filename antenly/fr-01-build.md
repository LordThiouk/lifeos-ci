# Antenly fr-01 — Build S2.2 (Nix 2026-12-09 15:10 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `c46314c7c448`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Suis le FullRun pour la tranche demandée.

## Tranche de ce job (une seule)
**S2.2 (V2 — Worker sur le pool)** — ancre `tools/inventory/pool.py:475` (`PoolWorker.cycle`) : brancher le worker sur le pool existant, ordre note puis priorité de `tools/inventory/pool.py:298` (`trial_order`), bascule vers l'URL suivante en 10 s maximum.
Preuve : `uv run pytest api/tests/ingest/test_stream_pool.py` (ISC-12) et `uv run pytest api/tests/ingest/test_isolation.py` (ISC-9). Dépend de : S2.1 (déjà signée).

## Obligation Papa
Ce build doit **coder**, puis **cocher dans l'ISA les features/ISC de cette tranche seulement**, avec leur preuve, via `ISATool tick --evidence` après rejeu du contrôle. Ne coche pas les features d'une autre tranche. Ne recolle pas une date. N'écris pas le carry à la main.

## Preuves périmées
Si la garde signale des preuves périmées de **cette** feature : rejoue seulement ces contrôles. Ne périme pas les autres features.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de close. Pas de verify. Pas de max. Ne lance pas S2.3+.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis résumé (SHA, fichiers touchés, ISC cochées, preuves).
