# Build (étape de chaîne) — Driver lot, rien à construire en périmètre

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md.

Contexte : Vera + Serena déjà passés (plan-only). Le préflight confirme 0 claim ouverte à construire dans ce périmètre ; seule ISC-50 (`scope:human`, captures « avant » absentes) est gelée hors périmètre build — rien à coder pour elle ici.

À faire :
1. Lance la suite de tests complète (`flutter test`) pour confirmer qu'aucune régression n'existe sur l'état actuel de la branche. N'exécute PAS `flutter build`/`flutter run`/gradle (interdit).
2. Ne touche à AUCUN fichier de code (lib/) ni à l'ISA — il n'y a rien à construire, cette étape sert uniquement à faire avancer la chaîne FullRun (build) vers l'étape verify.
3. Si la suite est verte (ou si les seuls échecs sont déjà documentés comme préexistants/non liés dans l'ISA — vérifie avant de conclure), conclus que l'étape build est un no-op légitime.
4. N'écris PAS dans l'ISA (pas ton rôle ici).

Flutter 3.44.8 hors dépôt (clone --depth 1 -b 3.44.8 .../flutter /tmp/fm/flutter), restaure pubspec.lock.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} (suite verte, rien à construire, aucun fichier modifié) ou {"status":"fail"} (régression réelle détectée, non documentée comme préexistante). Puis 3 lignes max : résultat de la suite, PROUVÉ vs INTERPRÉTÉ.
