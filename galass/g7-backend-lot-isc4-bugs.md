# ISATool only (LECTURE puis écritures ciblées) — Backend lot, ISC-4 (docs/BUGS.md)

Dépôt Galass_backend, branche integration/ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md (phase build). N'écris QUE via ISATool, 4 à 6 opérations max.

Contexte : ISC-4 exige que chaque bug de docs/BUGS.md **réellement traité par ce lot** (correctif livré et prouvé sur CETTE branche d'intégration, integration/ms-lot-20261129) passe de OUVERT/À REVÉRIFIER à CORRIGÉ/OBSOLÈTE avec preuve (SHA ou test), dans docs/BUGS.md ET dans docs/BUGS.md du dépôt Driver/Rider si le bug y est aussi listé.

ISC-4 ne dit PAS que tous les 37 bugs du fichier (17 OUVERT + 20 À REVÉRIFIER) doivent être fermés — seulement ceux que CE LOT a effectivement corrigés. Les bugs hors scope du lot (listés comme "nouvelle fonctionnalité" facturée à part : points 1,2,3,6,9,10 ; ou jamais mentionnés dans les Decisions du lot) restent dans leur état actuel, intacts.

À faire :
1. Lis l'ISA (Decisions + Learning + Features) et liste les IDs de bugs (CFG-*, R-*, D-*, N-*, MS-*, R8-*) explicitement mentionnés comme corrigés/traités DANS ce lot, avec un SHA ou une preuve de test sur integration/ms-lot-20261129 (pas sur une branche feature non mergée dans ce lot).
2. Pour CFG-1 et R8-5 : l'ISA dit "requires: branches feat/multistop-e2e-2026-11-15 (Driver) et feat/multistop-rider-close-2026-11-20 (Rider)". Vérifie par `git log`/`git branch -r --contains` si ces correctifs sont réellement mergés dans integration/ms-lot-20261129 (ou le dépôt concerné Driver/Rider). Si NON mergés → CFG-1/R8-5 restent OUVERT, ne pas y toucher.
3. Pour chaque bug confirmé corrigé ET prouvé SUR CETTE branche : modifie la ligne correspondante dans docs/BUGS.md (statut → CORRIGÉ ou OBSOLÈTE + SHA/preuve), via un commit git normal (pas ISATool pour ce fichier, c'est du code/docs, pas l'ISA).
4. Si après vérification AUCUN bug n'est prouvé corrigé sur cette branche précise (hors ceux déjà faits par g1/g2 : Bridge-1/Bridge-2/ISC-2), alors ISC-4 reste légitimement ouverte — NE COCHE PAS, documente dans Decisions pourquoi (ex: "aucun bug du lot n'a de preuve de correction sur cette branche à ce jour").
5. Coche ISC-4 par ISATool UNIQUEMENT si docs/BUGS.md est maintenant cohérent avec l'état réel du code sur cette branche pour les bugs du périmètre du lot (preuve = `rg` sur docs/BUGS.md citée).
6. Ne touche à AUCUN autre ISC. N'ouvre aucune PR, pas de push vers main.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} (ISC-4 cochée avec preuve, ou légitimement laissée ouverte avec raison documentée) ou {"status":"fail"} (doute, provenance KO). Puis 5 lignes max : bugs traités identifiés, décision ISC-4, PROUVÉ vs INTERPRÉTÉ.
