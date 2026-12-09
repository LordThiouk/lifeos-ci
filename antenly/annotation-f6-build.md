# Antenly annotation — Build correctif F6 (Nix 2026-12-09 15:10 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `9ad39f394377`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**, correctif build sur **F6 · Gel** seulement. Ce job est **seul** sur la branche (pas de concurrence).

## Constat verify code-review (vrai défaut)
**Garde FROZEN contournable** — ISC-20 « 100 % des écritures rejetées » non tenu structurellement.
- `api/src/antenly_api/annotation/corpus.py:72` (`_seal_ready`), `:93-111` (`__setattr__`), pas de `__delattr__`.
- `freeze.py:1193-1195` ; trou de test `test_freeze_immutability.py:206-244`.
- Reproduction : `del corpus.lifecycle` ou `corpus._seal_ready = False` puis mutation / re-gel.
Gravité : importante (confiance 88).

## À faire
- Rendre le gel structurel : `__delattr__`, protéger `_seal_ready` / `lifecycle`, tests de régression `del` + bascule marqueur.
- Recocher **seulement** les ISC F6 touchées (dont ISC-20 si tenue) via `ISATool tick --evidence` après rejeu.
- Ne touche pas les autres features (y compris le wip F0 `agreement.py`). Ne recolle pas une date. N'écris pas le carry à la main.
- Pas de verify, max, close, merge, push main, model=, task.yml ISA.

Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, garde FROZEN, ticks F6).
