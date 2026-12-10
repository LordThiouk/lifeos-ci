# Antenly fr-01 — Build ISC-19 seul (Nix 2026-12-10 18:40 Dakar)

Branche `cursor/fr01-isc19-1840-618d` @ `3e947d0ff037` (ne pousse PAS sur isa/fr-01-vera-2026-11-26).
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge**, phase build. **Une seule case** : **ISC-19** (anti-débruitage spectral).

## Faire
- Preuve : `uv run pytest api/tests/ingest/test_no_spectral_denoise.py` (depuis `api/` : `uv run pytest tests/ingest/test_no_spectral_denoise.py`).
- Code si le code/test manque ; commit tôt.
- Coche **seulement ISC-19** après preuve réelle (`ISATool tick --evidence`).
- **Ne coche pas** ISC-1, ISC-2, ISC-5, ISC-6, ISC-8, ISC-20.
- Ne lance aucun soak 24 h / 7 j / 30 j.
- Ne lance pas verify.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : ISC-19 coché ou non, commande, ISC-1/2/5/6/8/20 restent `[ ]`.
