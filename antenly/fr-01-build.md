# Antenly fr-01 — Build S3.2 (Nix 2026-12-09 22:50 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `3ad4831dde276593d57399511685eb8e9205040c`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche. S3.1 est signé (étape 4) — ne le refais pas.

## Tranche
**S3.2 — Cadence par chaîne** — ancre `migrations/postgres/001_init.sql:27` (cadence_*) et `api/src/antenly_api/security/app.py:505` (create_app) : cadence par chaîne validée à l'écriture, refus 4xx nommant le champ.
Preuve : `uv run pytest api/tests/ingest/test_cadence_validation.py` (ISC-14).
Dépend de : S1.1, S2.1 (déjà livrés).

Si le code est déjà sur la branche : dis-le, rejoue la preuve, coche seulement ce qui est prouvé pour S3.2 (ISC-14 si vert).
**Ne coche pas ISC-2** (soak 24 h hors tranche). Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S3.3+.
Ne lance pas verify.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC cochées).
