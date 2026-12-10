# Antenly annotation — F6 bypass FROZEN (Nix 2026-12-09 22:50 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` (HEAD au moment du job ; base connue `a6b61bf9…` si F0 pas encore fusionné sur la branche — travaille sur le tip courant de la branche).
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut F6**. Pas de F0, pas de verify, pas de Max.

## Défaut ouvert
**Protection FROZEN contournable** — `api/src/antenly_api/annotation/corpus.py` :
- `_seal_ready` n'est pas dans `FROZEN_GUARDED_FIELDS` (~L31, ~L72, ~L91, ~L106–111) : `corpus._seal_ready = False` puis `corpus.lifecycle = Lifecycle.INGESTED` **dégèle** un corpus FROZEN.
- Pas de `__delattr__` : suppression / contournement structurel possible.

## Correctif attendu
1. Rendre le scellement non contournable : verrouiller `_seal_ready` (et tout attribut qui désarme la garde) une fois FROZEN ; ajouter `__delattr__` refusant les champs protégés.
2. Tests de régression dans `api/tests/annotation/test_freeze_immutability.py` qui échouent avant le fix et passent après (bypass `_seal_ready`, `del` lifecycle/segments).
3. Rejoue seulement les cases F6 / ISC immutabilité touchées. Coche uniquement ce que tu prouves.

**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers:lignes, cases rejouées).
