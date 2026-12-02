# Backend lot — ISC-50 : ancrage outil sur la preuve ISC-50.1 du Rider (serré, sans exploration)

## Contexte (déjà vérifié et autorisé par Papa — n'en rediscute pas, n'explore rien)
Sur `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`,
la claim ISC-50 est `[x]` mais son tick humain `[scope:human]` est invalide (preuve modifiée
après signature). `buildGuard` l'exige donc à nouveau.

Papa autorise d'ancrer ISC-50 (backend) sur la preuve outil d'ISC-50.1 telle qu'ancrée dans
l'ISA **Rider** (`Galass_Rider`) :
- Test : `test/core/utils/mask_sensitive_information_test.dart`, 3/3 vert (Flutter 3.44.8).
- Résultat : `+221777777777 -> +2217******77`, longueur 13 conservée.
- Commit(s) Rider : `@2c090fc` (et `@53952cf`).

Ces valeurs sont déjà vérifiées et autorisées. Ne les re-vérifie pas, ne clone/lis aucun
dépôt pour les recontrôler.

## Tâche — EXACTEMENT ces 4 étapes, rien d'autre

1. Une seule commande pour cocher ISC-50 :
   ```
   bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
     MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md \
     --isc ISC-50 \
     --evidence "ancrage outil sur preuve Rider ISC-50.1 : flutter test mask_sensitive_information_test.dart 3/3 vert, +221777777777 -> +2217******77 longueur 13 conservée, Galass_Rider@2c090fc (et @53952cf), autorisé par Papa le 02/12"
   ```

2. Une seule commande pour la ligne Decisions :
   ```
   bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
     MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md \
     --section Decisions \
     --text "ISC-50 : ancrage outil sur preuve Rider (Galass_Rider ISC-50.1 : flutter test mask_sensitive_information_test.dart 3/3 vert, +221777777777 -> +2217******77 longueur 13, [@2c090fc]), autorisé par Papa le 02/12, à la place du human-tick."
   ```

3. Commit sur `integration/ms-lot-20261129` (message citant ISC-50). Ne pousse rien sur
   main. Ne merge rien.

4. Écris `/tmp/task_done.md` (1re ligne `{"status":"pass"}`, puis le SHA du commit produit)
   et arrête-toi immédiatement.

## Interdit
- N'explore rien, ne clone/lis aucun autre dépôt (y compris `Galass_Rider`), ne lance aucun
  test, aucune commande `flutter`/`gradle`.
- Ne touche à AUCUNE autre case de l'ISA.
- N'utilise pas d'autre outil qu'`ISATool.ts` pour écrire l'ISA (jamais d'édition manuelle).
- Ne fabrique aucune preuve : utilise exactement les valeurs données ci-dessus.

## Rapport attendu
- Confirmation du tick ISC-50 via `ISATool.ts` (ou l'écart exact empêchant le tick).
- SHA du commit produit sur Galass_backend.
