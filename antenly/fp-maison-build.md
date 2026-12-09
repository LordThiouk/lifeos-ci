# Antenly fingerprint maison — Build 1.1 (Nix 2026-12-09 13:10 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `67bb37541934`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge seule**, phase build.

## Tranche de ce job (une seule)
**1.1 — Vague 1 Mesure maison** (Forge) : latence `--speed` sur le jeu gelé, persister `out/replay/speed.json` (phases + ×temps réel).
Ancres : `scripts/corpus/preannot/replay.py:1086` (`run_speed`), `:1491` (`_speed_line`), `:83` (`SPEED_NAME`).
Preuve : `pytest api/tests/capture/test_replay.py -k temps_reel` ; `--speed` exit 0 sous 0,1× (ISC-5). Dépend de : 0.1 (déjà faite).
**Ne coche pas ISC-20.** Ne lance pas d'autre tranche. Ne lance pas verify.

## Preuves périmées
Si la garde signale des preuves périmées de **cette** feature : rejoue seulement ces contrôles via `ISATool tick --evidence`. Ne rejoue pas les features non touchées. Ne recolle pas une date. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de close, verify, max.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis résumé (SHA, speed.json, pytest temps_reel, ticks le cas échéant).
