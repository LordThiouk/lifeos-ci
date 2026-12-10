# Antenly annotation — tranche F0 règle-87 + A3 (Nix 2026-12-09 17:40 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ tête courante (après rejeu F0 A1–A4).
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**. Petite tranche F0 seulement : **règle des 87** et **A3**.

## Contexte
A1–A4 viennent d'être rejouées et recochées. A3 reste tenue par le recensement `review-750-frozen` **ou** par une règle de choix des 87 segments **dans le dépôt**. Papa (2026-11-21) : les deux taux 513/87 sont publiés séparément ; la règle des 87 manquait du dépôt.

## Mission
1. Si la règle des 87 n'est pas dans le code/tests : **l'implémenter** (déterministe, graine 20261102) + tests qui prouvent 0 choix manuel et la recomposition du sous-échantillon de 87.
2. Rejouer le contrôle A3 sur la tête courante.
3. Cocher **seulement** ce qui est prouvé via **ISATool tick --evidence** (SHA de la tête). Ne pas cocher F1+, freeze-750, ISC hors F0.
4. Si un contrôle échoue : décocher et expliquer. Ne pas inventer de preuve.

## Interdits
Pas freeze-750 (pour après). Pas F1+. Pas verify, max F9, merge, push main, force-push, model=, task.yml ISA, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
`{"status":"pass"}` ou `{"status":"fail"}`
Puis : ce qui a été codé ; A3 pass/fail + commande + SHA si recochée.
