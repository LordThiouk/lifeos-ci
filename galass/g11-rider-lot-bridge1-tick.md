# ISATool only — Rider lot, tick Bridge-1 (preuve déjà commitée)

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md. 2 opérations ISATool max.

Preuve déjà sur la branche (commit 5fad7476e) : test/presentation/screens/home/bridge1_service_order_test.dart — prouve que la liste de services Rider respecte l'ordre exact reçu de l'API. Suite complète verte sauf les 2 échecs goldens connus et hors scope (e2_frise_capture_test.dart, e2_frise_capture_stop1fait_test.dart, non liés à Bridge-1).

À faire :
1. Vérifie toi-même que le fichier test existe au tip et qu'il teste bien l'ordre exact (lis-le). Rejoue uniquement ce fichier : `flutter test test/presentation/screens/home/bridge1_service_order_test.dart` (Flutter 3.44.8 hors dépôt si besoin). Doit être vert.
2. Si vert : `ISATool tick Bridge-1` avec preuve = ce test + commit 5fad7476e (+ preuve backend déjà citée SHA 68325c51d run 46546640026).
3. `ISATool verify` après écriture, contrôle IDs avant/après.

Sortie /tmp/task_done.md : 1re ligne JSON {"status":"pass"} ou {"status":"fail"}. Puis 3 lignes.
