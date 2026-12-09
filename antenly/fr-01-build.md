# Antenly fr-01 — Build S1.1 (Nix 2026-12-09 11:45 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `2368d1dc`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**S1.1 (V1 — Schéma et migrations)** — ancre `migrations/postgres/001_init.sql:27` (table channel) : migration `migrations/postgres/003_ingestion.sql` ajoutant origin, provenance_type, provenance_at, media_type, media_type_at, cadence_window_s, cadence_interval_s, cadence_audio_timeout_s, ingest_region, ingest_server, failover_of. Preuve : `scripts/migrate.sh` applique la migration, puis `uv run pytest api/tests/ingest/test_open_catalogue.py` (ISC-22). Dépend de : S0.2 (déjà signée).

## Preuves périmées
Si la garde signale des preuves périmées : **rejoue** leurs contrôles, puis recocher seulement via `ISATool tick --evidence` avec preuve fraîche. Ne recolle pas une date. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- Ne lance pas d'autre tranche (S1.2…).
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé (SHA, migration, pytest ISC-22, ticks le cas échéant).
