# Build ciblé (correction) — Rider MS, 2 tests rouges post-carry

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129, HEAD après carry Serena (0e239ac2…). ISA : MEMORY/WORK/20261006-galass-rider-multistop/ISA.md (phase climbing, 48/48).

Contexte : le dernier `flutter test` complet donne 2 tests rouges (golden mismatch), les autres passent :
- test/manual/e2_frise_capture_stop1fait_test.dart — "E2b Rider frise — arrêt 1 fait, arrêt 2 orange"
- test/manual/e2_frise_capture_test.dart — "E2 capture Rider frise+feuille SOS — 2 arrêts, arrêt 1 actif"
Golden ciblé : /opt/cursor/artifacts/e2-frise/rider_frise_2arrets_stop1fait.png (et équivalent pour l'autre test).

À faire (lecture d'abord) :
1. Lis les deux fichiers de test et le widget qu'ils rendent. Compare visuellement ce que le code produit aujourd'hui vs ce que le golden attend (diff texte/couleur/éléments, pas juste pixel).
2. Cherche dans l'ISA/Decisions une règle Papa qui changerait l'attendu (ex. retrait d'un bandeau d'arrêts, changement de libellé). Si le code actuel est CONFORME à une décision Papa plus récente que le golden → le golden est obsolète : NE PAS régénérer (interdit --update-goldens), documente-le et marque le test en question comme non bloquant pour ce lot, STOP sans y toucher, laisse en échec et rapporte à Papa pour arbitrage golden vs code.
3. Si au contraire c'est une vraie régression de code (le golden reflète le comportement correct attendu et le code s'en écarte) → corrige le code (pas le test ni le golden) a minima, strictement scoppé à ce bug, sans toucher au reste.
4. Rejoue `flutter test test/manual/e2_frise_capture_stop1fait_test.dart test/manual/e2_frise_capture_test.dart` puis `flutter test` complet. Si tout vert → commit local scoppé (pas de push, le workflow s'en charge).
5. N'écris PAS dans l'ISA (ce n'est pas ton rôle ici) — seulement le code si correction nécessaire.

Flutter 3.44.8 hors dépôt (clone --depth 1 -b 3.44.8 .../flutter /tmp/fm/flutter), restaure pubspec.lock. INTERDIT : flutter build/run, gradle, --update-goldens.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} (si 2 tests + suite complète verts, corrigé ou golden jugé obsolète et neutralisé proprement par toi en lisant la règle Papa) ou {"status":"fail"} (si régression réelle non résolue ou doute). Puis 5 lignes max : cause trouvée, PROUVÉ vs INTERPRÉTÉ.
