# Antenly fr-01 — Build S3.2b (Nix 2026-12-10 02:45 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `02733acb9dd5bb022e40e810cd15578434bb253f`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche. S3.2a (validation cadence côté API) est déjà livrée — ne la reconstitue pas.

## Tranche S3.2b seulement
1. Écrire `api/tests/ingest/test_cadence_validation.py`.
2. Le lancer : `uv run pytest api/tests/ingest/test_cadence_validation.py` (depuis `api` si besoin).
3. Couverture attendue (ISC-14) : soumission d'une cadence **invalide** → **4xx nommant le champ** (`cadence_audio_timeout_s` quand timeout ≤ interval + window), jamais corrigée en silence ; cadence **valide** acceptée. Ancres : `migrations/postgres/003_ingestion.sql` (colonnes `cadence_*`) et `api/src/antenly_api/security/app.py` (`_cadence_from_write` / routes channel).
4. Si le test passe : cocher **ISC-14 uniquement** via `ISATool tick --evidence`. Pas d'autre coche.

**Ne coche pas ISC-2.** Ne lance pas verify. Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S3.3+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, test_cadence_validation, ISC-14 coché ou non).
