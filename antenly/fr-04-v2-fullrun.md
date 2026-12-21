# FR-04 segmentation — prompt ISA pour isa-pipeline (lifeos-ci)

ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`

Rôle : exécute **uniquement** l'étape FullRun correspondant à ton agent (Vera / Serena / build / verify / max) sur cette ISA. Ce prompt vaut pour **toutes** les étapes du pipeline ; ne t'arrête pas à l'étape courante au-delà de ta mission, laisse le pipeline enchaîner l'étape suivante.

Règles dures :
1. N'édite l'ISA que via `bun LIFEOS/TOOLS/ISATool.ts` (jamais Edit/Write/sed sur ISA.md).
2. Ne touche **aucun** autre chemin ISA produit hors cette branche.
3. Commits avec `[skip ci]` dans le message (0 minute Actions antenly).
4. Traite les ISC et anti-critères ouverts de cette ISA selon ton rôle et la feature qui t'est assignée ; ne coche rien sans preuve vérifiable.
5. Aucune ISC ouverte ne porte `[scope:human]` formel ; ne pas inventer ni poser ce marqueur.
6. Ne touche jamais `main`/`master` ; pas de merge, pas de force-push.
7. Écris `/tmp/task_done.md` avec première ligne `{"status":"pass"}` ou `{"status":"fail"}` puis arrête-toi.

Objectif de l'étape courante : faire progresser le plan/build/verify selon ton agent jusqu'à la porte suivante, sans inventer de périmètre hors ISA.
