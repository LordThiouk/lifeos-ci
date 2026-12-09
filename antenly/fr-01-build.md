# Antenly fr-01 — Build S0.2 (Nix 2026-12-09 03:50 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `fa6b582`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**S0.2 (V0 — Harnais)** — ancre `api/tests/capture/conftest.py:1` (patron de conftest) : créer `api/tests/ingest/conftest.py` et les fixtures HLS et manifeste. Preuve : `uv run pytest api/tests/ingest -q` collecte sans erreur d'import. Dépend de : S0.1 (déjà signée).

## Preuves périmées
Si la garde signale des preuves périmées : **rejoue** leurs contrôles, puis recocher seulement via `ISATool tick --evidence` avec preuve fraîche. Ne recolle pas une date. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- Ne lance pas d'autre tranche (S1.1…).
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé (SHA, collect pytest ingest, ticks le cas échéant).
