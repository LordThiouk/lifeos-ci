# Antenly fr-01 — Build S4.1 (Nix 2026-12-10 12:50 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `ba3faa9ef3fe1ba0ef9497b7c00d9a85abe2cab7`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Étape 4 déjà signée (S3.3). Une seule tranche du plan Serena.

## Tranche S4.1 seulement
Ancre plan Serena : `tools/inventory/pool.py` (invalidation / backoff) — backoff Icecast borné à 30 s, échec local sans passage en unavailable, arrêt réel en unavailable sous 60 s.
- Code si le code manque.
- Preuves : `uv run pytest api/tests/ingest/test_local_failure_isolation.py` (ISC-15), `test_reconnect.py` (ISC-4) et `test_isolation.py` (ISC-9) selon Test Strategy.
- Coche **uniquement** les ISC de S4.1 que tu prouves, via `ISATool tick --evidence` après les tests verts. Ne touche plus aux fichiers après le tick.

**Ne coche pas ISC-2** (test 24 h reste à faire). Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S4.2+, S5+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC cochés, ISC-2 `[ ]`).
