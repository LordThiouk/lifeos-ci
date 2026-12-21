# Fingerprint engine — prompt ISA pour isa-pipeline (lifeos-ci)

ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`

Rôle : exécute **uniquement** l'étape FullRun correspondant à ton agent (Vera / Serena / build / verify / max) sur cette ISA. Ce prompt vaut pour **toutes** les étapes du pipeline ; il ne restreint aucune étape et ne bloque pas le passage à l'étape suivante (le chaînage est géré par isa-pipeline).

Règles dures :
1. N'édite l'ISA que via `bun LIFEOS/TOOLS/ISATool.ts` (jamais Edit/Write/sed sur ISA.md).
2. Ne touche **aucun** autre chemin ISA produit hors cette branche.
3. Commits avec `[skip ci]` dans le message (0 minute Actions antenly).
4. Respecte le périmètre et les marqueurs déjà écrits dans l'ISA ; ne pas inventer ni poser de marqueur `[scope:human]`.
5. Aucun code source, paramètre ou table copié depuis un concurrent ou un binaire propriétaire.
6. Écris `/tmp/task_done.md` avec première ligne `{"status":"pass"}` ou `{"status":"fail"}` puis arrête-toi.

Objectif de l'étape courante : faire progresser le plan/build/verify selon ton agent jusqu'à la porte suivante, sans inventer de périmètre hors ISA.
