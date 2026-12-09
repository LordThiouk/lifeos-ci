# Antenly fingerprint maison — Build 0.1 r2 (Nix 2026-12-09 03:50 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `e5a897f`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge seule**, phase build.

## Tranche de ce job (une seule)
**0.1 — Vague 0 Gel commun** (Forge) : geler les 67 fichiers / 190 décisions : sha256 de la vérité et de `items.json`.
Ancres : `data/annotation/pubjingle-truth/truth-2026-11-15.json` ; `scripts/corpus/preannot/replay.py:79` (`ITEMS_NAME`).
Preuve : recompte indépendant 190 items + sha256 identiques à `.fullrun/verify-isc15_BENCH.md` (lecture seule).

## Consigne Nix 03:50 — preuves périmées ISC-1 à ISC-19
Le build 0.1 précédent a échoué à la signature : 19 preuves périmées (code changé depuis les ticks, notamment `replay.py` / `test_replay.py`).
1. **Rejoue** les contrôles de ISC-1 à ISC-19 (commandes de la Test Strategy / Verification).
2. **Ne recocher** que si le contrôle tient, preuve fraîche via `ISATool tick --evidence`.
3. Si un contrôle échoue : corrige dans ce build, puis rejoue.
4. Si les 19 ne tiennent pas en 28 min : arrête-toi ; liste frais vs encore périmés. Ne relance pas après timeout.
5. **Ne coche pas ISC-20. Ne rouvre pas les choix ISC-20.**
6. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de close, verify, max. Pas d'autre tranche.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md (une seule écriture)
Première ligne : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé (SHA, gel 0.1, ISC-1..19 frais/périmés).
