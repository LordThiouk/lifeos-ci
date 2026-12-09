# Antenly annotation — Build correctif F0 (Nix 2026-12-09 14:10 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `9a774ca7a60c`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**, correctif build sur **F0 · Cross-cutting** seulement.

## Constats verify code-review (à corriger)
1. **A3 faussement coché** — `ISA.md` A3 `[x]` alors que la règle des 87 segments n'est pas dans le dépôt (`agreement-v1` le dit) ; `scripts/annotation/agreement.py:153-181` stub `_compute_ranks_from_csv` → `{}` / strates perdues en silence. Gravité : critique/importante.
2. **A1 ne scanne pas freeze-750** — `api/tests/annotation/test_correction_rates.py:571-586` ne couvre que `freeze-v1`. Gravité : importante.
3. **A2 sonde faible** — `test_review_v1_manifest.py` tolère `original` absent. Gravité : importante.

## À faire
- Corriger le code (et les tests) pour que A1–A4 tiennent structurellement.
- Recocher **seulement** les claims F0 touchées via `ISATool tick --evidence` après rejeu. Si A3 n'est pas satisfaite : **décocher** A3 (ISATool) plutôt que de mentir — ou livrer la règle rejouable puis recocher.
- Ne touche pas F1–F9 hors F0. Ne recolle pas une date. N'écris pas le carry à la main.
- Pas de verify, max, close, merge, push main, model=, task.yml ISA.

Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ticks F0).
