# Max (step 7, LECTURE SEULE) — Driver multistop

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : MEMORY/WORK/20261006-galass-driver-multistop/ISA.md (phase complete attendue, 22/22).

Rôle : GO/NO-GO pour le Close. Tu ne modifies RIEN (ni code, ni ISA, ni push, ni .fullrun).

À faire :
1. Lis l'ISA : tous les ISC cochés, 0 case ouverte, preuves présentes.
2. Vérifie le tip. Verify×3 déjà faits : code-reviewer PASS, Silas PASS, Forge audit PASS (au SHA 133d991). Le seul commit postérieur est bc10f00 (wip Forge, fichier audit-bundle.md uniquement) : confirme par git diff 133d991..HEAD --stat que seul audit-bundle.md change. Si autre chose a changé : BLOCK.
3. Installe Flutter 3.44.8 HORS repo (git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter), restaure pubspec.lock, puis rejoue flutter test (et flutter analyze). INTERDIT : flutter build/run, gradle, --update-goldens.
4. Aucun secret dans les fichiers lus.

Sortie : écris /tmp/task_done.md dont la 1re ligne est EXACTEMENT {"status":"pass"} ou {"status":"fail"} (JSON strict), puis 5 lignes max : tests rejoués (nombres), SHA audité, PROUVÉ vs INTERPRÉTÉ. En cas de doute : fail.
