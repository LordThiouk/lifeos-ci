# Antenly fr-01 — Build S1.2 (Nix 2026-12-09 12:30 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `a786181799e5`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**S1.2 (V1 — Schéma et migrations)** — ancre `migrations/postgres/001_init.sql:55` (table source) : migration ajoutant origin et client sur le pool, alignée sur `tools/inventory/pool.py:41` (STREAM_COLUMNS) et `tools/inventory/pool_console.py:125` (console privée). Preuve : `uv run pytest api/tests/ingest/test_stream_pool.py` (ISC-12). Dépend de : S1.1 (déjà signée).

## Preuves périmées
Si la garde signale des preuves périmées de **cette** feature : rejoue seulement ces contrôles, puis recocher via `ISATool tick --evidence`. Ne périme pas / ne rejoue pas les autres features. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- Ne lance pas d'autre tranche (S1.3…).
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé (SHA, migration pool/source, pytest ISC-12, ticks le cas échéant).
