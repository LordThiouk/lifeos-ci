# Build ciblé (correction) — Rider MS, adapter les 2 tests "manual" frise (décision Papa)

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129. ISA : MEMORY/WORK/20261006-galass-rider-multistop/ISA.md (phase climbing).

Contexte (2 tentatives précédentes) : `flutter test` complet donne 2 tests rouges :
- test/manual/e2_frise_capture_stop1fait_test.dart — "E2b Rider frise — arrêt 1 fait, arrêt 2 orange"
- test/manual/e2_frise_capture_test.dart — "E2 capture Rider frise+feuille SOS — 2 arrêts, arrêt 1 actif"

Cause déjà identifiée (tentative précédente, run 46588493454) : ces deux tests comparent le rendu à des fichiers sous `/opt/cursor/artifacts/e2-frise/...` (chemin local à la machine Cursor de Papa), qui n'existe pas du tout sur ce runner CI → `Could not be compared against non-existent file`. Ce ne sont PAS des goldens du dépôt (le vrai gate `test/goldens/rider` tourne et passe séparément, lui ne touche pas à ce chemin).

Décision Papa (01/12 07:01) : « les tests doivent être adaptés par rapport au golden, les tests sont sûrement obsolètes ». Donc : adapter/corriger CES DEUX TESTS, pas le code, pas les vrais goldens du dépôt.

À faire :
1. Lis les deux fichiers de test en entier (`test/manual/e2_frise_capture_test.dart`, `test/manual/e2_frise_capture_stop1fait_test.dart`) et comprends ce qu'ils font : capture-t-il une image pour comparaison manuelle locale (outil de debug pour Papa), ou prétendent-ils être un vrai test de non-régression CI ?
2. Si ce sont des scripts de capture manuelle (pas un vrai gate CI, juste un outil pour générer des PNG à comparer à la main sur la machine de Papa) : adapte-les pour qu'ils ne cassent plus `flutter test` en CI — soit en les sortant du chemin de découverte standard des tests (dossier/convention déjà utilisé ailleurs dans le repo pour des tests manuels, si tu en trouves un), soit en les faisant pointer vers un chemin de golden qui EXISTE réellement dans le dépôt (`test/goldens/rider/...` ou équivalent déjà committé), soit en les transformant en `skip: true` documenté avec la raison exacte (chemin Cursor local absent en CI). Ne régénère AUCUN golden (`--update-goldens` interdit), ne touche à aucune image PNG du dépôt.
3. Ne touche à aucun code de production (lib/).
4. Rejoue `flutter test test/manual/e2_frise_capture_stop1fait_test.dart test/manual/e2_frise_capture_test.dart` puis `flutter test` complet. Si tout vert → commit local scoppé aux 2 fichiers de test modifiés (pas de push, le workflow s'en charge).
5. N'écris PAS dans l'ISA (pas ton rôle ici) — seulement les 2 fichiers de test.

Flutter 3.44.8 hors dépôt (clone --depth 1 -b 3.44.8 .../flutter /tmp/fm/flutter), restaure pubspec.lock. INTERDIT : flutter build/run, gradle, --update-goldens.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} (si suite complète verte après adaptation des 2 tests) ou {"status":"fail"} (si régression réelle découverte en cours de route, ou doute). Puis 5 lignes max : ce qui a été changé dans les 2 fichiers, PROUVÉ vs INTERPRÉTÉ.
