# Antenly fr-01 — Build S1.3 (Nix 2026-12-09 13:10 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `adc01adcaf3f`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**S1.3 (V1 — Schéma et migrations)** — ancre `migrations/clickhouse/001_init.sql:46` (kpi_value) : tables state_window et coverage_hour (fenêtres de 10 s, états, couverture horaire), appliquées par `scripts/migrate.sh:75`. Preuve : `uv run python -m antenly_api.eval.coverage --window=10s --hourly` (ISC-13). Dépend de : S1.1 (déjà signée).

## Preuves périmées
Si la garde signale des preuves périmées de **cette** feature : rejoue seulement ces contrôles, puis recocher via `ISATool tick --evidence`. Ne périme pas / ne rejoue pas les autres features. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- Ne lance pas d'autre tranche (S2.1…).
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé (SHA, migrations ClickHouse state_window/coverage_hour, preuve ISC-13, ticks le cas échéant).
