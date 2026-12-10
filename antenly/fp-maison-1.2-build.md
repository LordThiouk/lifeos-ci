# Antenly fingerprint maison — Build 1.2 (Nix 2026-12-09 15:10 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Lance **seulement** si ISC-5 (tranche 1.1) est déjà cochée avec preuve fraîche.

## Tranche de ce job (une seule)
**1.2 Rappel + faux positifs + matrice par station** — `--build` puis `--replay`.
Ancres : `replay.py` (`run_build`, `run_replay`, `_markdown`) ; barème `build.py` (`proposed_class`, `classify_cluster`, `JINGLE_MAX`/`PUB_MAX`).
Preuves : `test_confusion_recomptee_depuis_items_json`, `test_les_compteurs_publies_egalent_la_matrice`, `test_proposed_class_applique_les_plafonds_par_occurrence`.

## Obligation Papa
Ce build doit **coder** si besoin, puis **cocher seulement les ISC/features de 1.2** prouvées, via `ISATool tick --evidence` après rejeu. **Ne coche pas ISC-20.** Ne recolle pas une date. N'écris pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de verify, max, close. Ne lance pas 1.3+.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, code, ticks).
