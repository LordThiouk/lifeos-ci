# Antenly annotation — Build F0 tranche règle-87 + A3 (Nix 2026-12-09 16:40 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `9ad39f394377`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**, **petite tranche F0 seulement**. Ce job est **seul** sur la branche.

## Périmètre (uniquement)
1. **Règle des 87** — aujourd'hui absente du dépôt (`agreement.py` le dit encore). Encode une règle rejouable (rang/strate) qui produit les 87 hors premiers 100 rangs, avec test.
2. **A3** — coché à tort / ambigu (scope:human « règle des 87 absente » vs recensement 750). Après la règle des 87 (ou preuve honnête du recensement) : recocher A3 **seulement** si prouvé, via ISATool ; sinon laisser ouvert / corriger le record. Ne pas inventer une preuve.

## Hors périmètre (tranche suivante)
- A1 qui ne scanne pas freeze-750
- Gel FROZEN / F6
- Autres features

## Obligation
Corriger le code, rejouer les contrôles de **cette** tranche, cocher **seulement** ce qui est prouvé. Ne recolle pas une date. N'écris pas le carry à la main.
lifeos_ref attendu côté workflow : `cursor/buildguard-papa-stale-618d` (timeout git log corrigé).

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, F0 entier, F6.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, règle des 87, statut A3, tests).
