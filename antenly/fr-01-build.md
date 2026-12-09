# Antenly fr-01 — Build S2.3 (Nix 2026-12-09 17:20 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `38c10a73ec5a`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche.

## Contexte ISC-7
À la tête actuelle, ISC-7 n'est **pas** périmée (preuve `[@b067f02]`, aucun fichier du périmètre n'a changé depuis).
Le job S2.3 précédent a échoué parce que l'agent a modifié du code dans le périmètre ISC-7 **pendant** le run (modifs non poussées).
Si tu touches `tools/inventory/capture.py`, `scripts/capture.sh` ou `api/tests/ingest/test_capture_tap.py` : **rejoue d'abord** la preuve ISC-7 (ffprobe + pytest tap), puis coche via ISATool. Ne recolle pas un SHA.

## Tranche
**S2.3 (V2 — TV HLS son seulement)** — ancre `tools/inventory/probe.py:306` (`build_ffmpeg_cmd`) : TV HLS son seulement, variante la plus basse, bascule si les segments arrivent en retard.
Preuve : `uv run pytest api/tests/ingest/test_hls.py` (ISC-11) et ISC-2. Dépend de : S2.2 (déjà signée).

Si le code est déjà sur la branche : dis-le, rejoue les preuves, coche seulement ce qui est prouvé pour S2.3.
Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S3+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d` (garde pathspecs corrigée).

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC cochées, ISC-7).
