# Antenly fr-01 — Build S3.2a (Nix 2026-12-10 00:00 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `3ad4831dde276593d57399511685eb8e9205040c`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche. S3.2 monolithique a timeout — ne le reconstitue pas. S3.1 est déjà signé.

## Tranche S3.2a seulement
**Validation de cadence à l'écriture, côté API uniquement.**
Ancres : `migrations/postgres/003_ingestion.sql` (colonnes `cadence_*` déjà présentes) et `api/src/antenly_api/security/app.py` (create_app / routes channel).
Une combinaison invalide (ex. `cadence_audio_timeout_s` qui n'excède pas `interval + window`) doit être refusée en **4xx nommant le champ**, jamais corrigée en silence. Une combinaison valide est acceptée.

**Hors scope de cette run** : `api/tests/ingest/test_cadence_validation.py` et le cochage d'ISC-14 (= job S3.2b plus tard). Ne crée pas ce test ici ; tu peux laisser un smoke minimal inline seulement si indispensable pour prouver la route, mais ISC-14 reste non coché.

Si le code API existe déjà : dis-le, rejoue un smoke d'écriture, ne recois pas S3.2b.
**Ne coche pas ISC-2.** Ne coche pas ISC-14 dans cette run. Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S3.2b+, S3.3+.
Ne lance pas verify.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers API, ticks).
