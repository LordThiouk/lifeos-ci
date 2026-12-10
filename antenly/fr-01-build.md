# Antenly fr-01 — Build S3.3 (Nix 2026-12-10 03:15 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `131496ddbb19351408eab085bd93d0d3d905816c`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Étape 4 déjà signée (S3.2a+S3.2b). Une seule tranche du plan Serena.

## Tranche S3.3 seulement
Ancre plan Serena : `tools/inventory/pool.py` (`media_type_of`) et colonnes `migrations/postgres/003_ingestion.sql` / channel.
- Type de média détecté au contenu et persisté **daté**.
- Provenance typée et datée ; écart d'inventaire publié.
- Code si le code manque ; tests de preuve : `uv run pytest api/tests/ingest/test_media_type_detect.py` (ISC-16) et `uv run python -m antenly_api.ingest.provenance_audit` / tests associés (ISC-21).
- Coche **uniquement** les features/ISC de S3.3 que tu prouves (ISC-16, ISC-21 si verts), via `ISATool tick --evidence`.

**Ne coche pas ISC-2.** Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S4+, S5+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC-16/21, ISC-2 `[ ]`).
