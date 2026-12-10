# Antenly annotation — Forge audit F3 après build #96 (Nix 2026-12-10 19:55 Dakar)

Dépôt antenly, branche `cursor/annot-f3-build-1920-618d` (PR #96) @ tip courant.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Rôle : **forge-audit**, feature **F3** uniquement. Lecture seule. `no_cache=true`.
Tu n'écris que `/tmp/task_done.md`. Aucun commit, aucun tick, aucun push.

## Contexte
Le build F3 a décoché ISC-8 et ISC-36 (`[ ]`) pour honnêteté DEFERRED-HUMAN. Progrès ISA 43/50.
ISC-8 et ISC-36 restent vides pour Papa, comme ISC-32, ISC-43, ISC-47.
ISC-6 et ISC-10 restent vides (phase 2).

## Gardés pour avant F9 (ne pas rouvrir en BLOCK)
- Points moyens Silas F0
- Forge F1 : W-1 et W-2
- **Finding 2 de Forge F3** : la sonde `_reviewed_manifest` ne lit pas `corrected_by` ni `corrected_at`

## Consigne
1. Note `git rev-parse HEAD` et la branche.
2. Audite F3 (ISC-7, ISC-8, ISC-9, ISC-36 ; ISC-10 hors périmètre).
3. Vérifie que ISC-8 et ISC-36 sont bien `[ ]` et cohérents avec Remaining Work / DEFERRED-HUMAN.
4. Contenu **complet** : `## Forge audit`, findings fichier:ligne, verdict.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis le contenu complet de la revue.
