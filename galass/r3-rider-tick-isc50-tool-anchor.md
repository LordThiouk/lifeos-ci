# Rider lot — ISC-50 : ancrage outil (serré, sans exploration)

## Contexte (déjà vérifié et autorisé par Papa — n'en rediscute pas, n'explore rien)
Sur `integration/rider-ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`,
la claim ISC-50 est `[x]` mais son tick humain `[scope:human]`, signé par Papa le 30/11, est
invalide depuis le commit `d293b920` (preuve modifiée après signature). `buildGuard` l'exige
donc à nouveau.

ISC-50.1 a sa propre preuve outil, déjà ré-ancrée et valide :
- Test : `test/core/utils/mask_sensitive_information_test.dart`, 3/3 vert (Flutter 3.44.8).
- Résultat : `+221777777777 -> +2217******77`, longueur 13 conservée.
- Refs commit : `@2c090fc` (ré-ancrage 2026-12-01), `@53952cf` (ré-ancrage antérieur).

Ces valeurs sont déjà vérifiées et autorisées. Ne les re-vérifie pas.

## Tâche — EXACTEMENT ces 4 étapes, rien d'autre

1. Une seule commande pour cocher ISC-50 :
   ```
   bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
     MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md \
     --isc ISC-50 \
     --evidence "ancrage outil sur preuve ISC-50.1 : flutter test mask_sensitive_information_test.dart 3/3 vert, +221777777777 -> +2217******77 longueur 13 conservée, @2c090fc (et @53952cf), autorisé par Papa le 02/12"
   ```

2. Une seule commande pour la ligne Decisions :
   ```
   bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
     MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md \
     --section Decisions \
     --text "ISC-50 : ancrage outil autorisé par Papa le 02/12, à la place du human-tick (preuve = ISC-50.1 : flutter test mask_sensitive_information_test.dart 3/3 vert, +221777777777 -> +2217******77 longueur 13, [@2c090fc])."
   ```

3. Commit sur `integration/rider-ms-lot-20261129` (message citant ISC-50 et la preuve
   d'ISC-50.1). Ne pousse rien sur main. Ne merge rien.

4. Écris `/tmp/task_done.md` (1re ligne `{"status":"pass"}`, puis le SHA du commit produit)
   et arrête-toi immédiatement.

## Interdit
- N'explore rien, ne lance aucun test, aucune commande `flutter`/`gradle`, aucun `--dry-run`.
- Ne touche à AUCUNE autre case de l'ISA (ni ISC-50.1 lui-même, ni ISC-75, ni ISC-84, ni
  aucune autre).
- N'utilise pas d'autre outil qu'`ISATool.ts` pour écrire l'ISA (jamais d'édition manuelle).
- Ne fabrique aucune preuve : utilise exactement les valeurs données ci-dessus.
- Ne diagnostique pas le bug `checkedIscIds` (troncature ISC-50.1 → ISC-50) : hors sujet ici.

## Rapport attendu
- Confirmation du tick ISC-50 via `ISATool.ts` (ou, si impossible, l'écart exact empêchant
  le tick).
- SHA du commit produit.
