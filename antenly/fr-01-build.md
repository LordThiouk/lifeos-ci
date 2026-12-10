# Antenly fr-01 — Build S4.4 (Nix 2026-12-10 16:15 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. S4.3 est faite et signée (étape 4). ISC-7 et ISC-11 ont été rejoués avec leurs vrais contrôles (ffprobe + pytest). **Une seule tranche** : **S4.4**.

## Tranche S4.4
Ancre : `tools/inventory/pool.py:475` (PoolWorker.cycle) et `migrations/postgres/001_init.sql:32` (channel.region).
Assigner chaque chaîne à un serveur d'ingestion par région (`ingest_region`, `ingest_server`) et basculer automatiquement ses chaînes vers une machine de secours (`failover_of`) quand le serveur tombe, sans interrompre les autres régions.

- Code si le code manque ; preuve : `uv run pytest api/tests/ingest/test_region_failover.py` (ISC-23).
- Commit tôt (dans les ~5 premières minutes) dès qu'il y a du code/tests.
- Coche **uniquement** ISC-23 après preuve réelle (`ISATool tick --evidence`).
- Si tu modifies un fichier cité par une autre preuve : **garde** la modification, documente-la, et **ne la rejoue pas ici** — job séparé.

**Ne coche pas ISC-2.** Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S5+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (fichiers, ISC-23, fichiers touchant d'autres preuves, ISC-2 `[ ]`).
