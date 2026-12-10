# Antenly annotation — F6a bypass FROZEN (Nix 2026-12-10 00:00 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `a6b61bf9d3966224df5afe8add90b593a466636c`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut F6a**. Pas de F0, pas de verify, pas de Max.
F0-A1 a échoué au carry (preuves périmées hors scope) — ne le refais pas ici.

## Défaut
`api/src/antenly_api/annotation/corpus.py` : `_seal_ready` n'est pas dans `FROZEN_GUARDED_FIELDS` ; `corpus._seal_ready = False` puis `lifecycle = INGESTED` dégèle un corpus FROZEN. Pas de `__delattr__` protecteur.

## Correctif F6a seulement
1. Verrouiller `_seal_ready` (et tout attribut qui désarme la garde) une fois FROZEN.
2. Ajouter `__delattr__` refusant les champs protégés sur un corpus FROZEN.
3. Tests de régression dans `api/tests/annotation/test_freeze_immutability.py` (bypass `_seal_ready`, `del` lifecycle/segments).

Rejoue et coche les cases F6 / immutabilité touchées. Si FullRunBuildGuard signale `stale` après ton diff, rejoue et recocher via `ISATool tick --evidence` **uniquement** les ISC listés stale invalidés par `corpus.py` / `test_freeze_immutability.py` — pas F0-A1, pas agreement.py.
**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers:lignes, cases rejouées).
