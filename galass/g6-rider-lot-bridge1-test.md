# Build ciblé — Rider lot, écrire le test manquant Bridge-1

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md (phase build).

Contexte : Bridge-1 = l'ordre des services posé dans l'admin = réponse API = liste affichée côté Rider. Le backend a déjà une preuve PHPUnit (SHA 68325c51d, run 46546640026). Il manque un test Rider qui prouve que la liste de services rendue à l'écran respecte EXACTEMENT l'ordre reçu de l'API (pas juste des goldens image).

À faire :
1. Trouve le controller/widget qui reçoit la liste des services (vehicle types / categories) côté home/booking Rider et l'affiche à l'écran (ex. home_controller ou équivalent, cherche "service" / "vehicle" / "category" list).
2. Écris un test flutter (unit ou widget, SANS golden) qui : injecte une réponse API mockée avec un ordre de services précis (ex. 3 services dans un ordre non trivial) → vérifie que la liste obtenue/affichée respecte cet ordre exact (comparer les indices, pas un rendu pixel).
3. Lance ce test + `flutter analyze` sur les fichiers touchés. Doit passer au vert.
4. Rejoue `flutter test` complet pour vérifier 0 régression (les 2 échecs goldens connus sur e2_frise_* restent hors scope, ignore-les s'ils sont encore présents et documente-le).
5. Commit local scoppé au test + fichier source minimal si besoin (ne touche à rien d'autre). Pas de push (le workflow s'en charge).
6. N'écris PAS dans l'ISA toi-même.

Flutter 3.44.8 hors dépôt (clone --depth 1 -b 3.44.8 .../flutter /tmp/fm/flutter), restaure pubspec.lock. INTERDIT : flutter build/run, gradle, --update-goldens.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} (test écrit + vert, preuve d'ordre exact) ou {"status":"fail"}. Puis 5 lignes max : fichier de test créé, verdict, PROUVÉ vs INTERPRÉTÉ.
