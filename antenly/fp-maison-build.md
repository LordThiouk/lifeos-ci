# Antenly fingerprint maison — Build 1.3 (Nix 2026-12-09 16:40 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `f33f00a28b7a`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Engineer**, phase build. Une seule tranche.

## Tranche
**1.3 Robustesse bruit 10 dB + MP3 64 k** (conditions ISC-2, aucune valeur inventée).
Ancres : `api/tests/capture/test_fprint.py` (`test_mp3_64k_bruit_10db_persiste`), `scripts/corpus/preannot/fprint.py` (`probe`, `fingerprints`).
Preuve : `pytest api/tests/capture/test_fprint.py -k mp3_bruit` ; taux de récupération au barème.

Si le code/tests sont déjà sur la branche et verts : dis-le, ne recode pas pour la forme, rejoue la preuve et coche **seulement** ce qui est prouvé pour 1.3.
**Ne coche pas ISC-20.** Ne recolle pas une date. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, 1.4+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, code ajouté ou déjà présent, ticks).
