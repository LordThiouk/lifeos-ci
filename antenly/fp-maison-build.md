# Antenly fingerprint maison — Build 1.1-tick ISC-5 (Nix 2026-12-09 14:10 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `82cc96ee6a7d`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge seule**, phase build. **Pas de nouvelle feature code** : 1.1 a déjà codé (`replay.py`, `api/tests/capture/test_speed.py`) mais a signé sans recocher sa feature.

## Tranche de ce job (une seule)
**1.1-tick** — recocher **seulement ISC-5** (latence / `--speed` / `speed.json`), via `ISATool tick --evidence`, après avoir **rejoué** le contrôle de preuve.
- Preuve attendue : `pytest api/tests/capture/test_speed.py -q` et/ou `pytest api/tests/capture/test_replay.py -k temps_reel` ; `--speed` sous 0,1× si le corpus le permet.
- Ancres : `scripts/corpus/preannot/replay.py` (`run_speed`, `_speed_line`, `SPEED_NAME`).
- **Ne coche pas ISC-20.** Ne coche aucune autre ISC. Ne recolle pas une date. N'écris pas le carry à la main.
- Ne lance pas 1.2, verify, max, close.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis résumé (SHA, commandes rejouées, tick ISC-5 uniquement).
