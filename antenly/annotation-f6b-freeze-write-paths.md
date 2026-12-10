# Antenly annotation — F6b chemins d'écriture freeze.py (Nix 2026-12-10 02:45 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` (tête au moment du job ; F0-A1 doit déjà être poussé avant ce run).
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut : F6b**. Pas de F0, pas de F6a, pas de verify, pas de Max.

## Prérequis
F6a (verrou `_seal_ready` / `__delattr__` dans `corpus.py`) est déjà livré. F0-A1 freeze-750 est déjà sur la branche. Ne les refais pas.

## Défaut F6b
Chemins d'écriture dans `api/src/antenly_api/annotation/freeze.py` : s'assurer que **toutes** les voies d'écriture post-gel (API / CLI / édition directe de sceau, dont refus d'écraser un sceau existant ~`_refuse_existing_seal` / `SealExists`, transition FROZEN) refusent toute mutation ou écrasement nommé — aligné ISC-20 / ISC-34. Compléter les tests dans `api/tests/annotation/test_freeze_immutability.py` pour ces chemins `freeze.py` seulement.

Rejoue et coche uniquement les cases F6 / immutabilité / écriture touchées par ce diff. Si FullRunBuildGuard signale `stale`, rejoue via `ISATool tick --evidence` **uniquement** les ISC invalidés par `freeze.py` / `test_freeze_immutability.py`.

**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close, F0.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, chemins freeze.py, ticks).
