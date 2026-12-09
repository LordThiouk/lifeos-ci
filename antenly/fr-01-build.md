# Antenly fr-01 — Build S2.1 (Nix 2026-12-09 14:10 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `a8319c0c8f3e`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Engineer**, phase build. Suis le FullRun pour la tranche demandée.

## Tranche de ce job (une seule)
**S2.1 (V2 — Worker de capture)** — ancre `scripts/capture.sh:110` (boucle while) et `scripts/capture.sh:120` (curl vers ffmpeg) : worker indépendant par chaîne, adaptateurs HTTP progressif, HLS et Icecast, FFmpeg LGPL, sortie 8 kHz mono s16le.
Preuve : `ffprobe -v error -select_streams a:0 -show_streams <tap>` (ISC-7) et `uv run pytest api/tests/ingest/test_reconnect.py` (ISC-4). Dépend de : S1.1 (déjà signée).

## Obligation Papa
Ce build doit **coder**, puis **cocher dans l'ISA les features/ISC de cette tranche seulement**, avec leur preuve, via `ISATool tick --evidence` après rejeu du contrôle. Ne coche pas les features d'une autre tranche. Ne recolle pas une date. N'écris pas le carry à la main.

## Preuves périmées
Si la garde signale des preuves périmées de **cette** feature : rejoue seulement ces contrôles. Ne périme pas les autres features.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de close. Pas de verify. Pas de max. Ne lance pas S2.2+.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis résumé (SHA, fichiers touchés, ISC cochées, preuves).
