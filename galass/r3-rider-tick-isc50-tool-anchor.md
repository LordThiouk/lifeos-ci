# Rider lot — ISC-50 : ancrage outil (autorisé par Papa, pas de re-signature)

## Contexte
Sur `integration/rider-ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`,
la claim ISC-50 (ligne ~103) est `[x]` mais son tick humain `[scope:human]`, signé par Papa le 30/11,
est invalide depuis le commit `d293b920` (intitulé de preuve modifié après signature ; valide seulement
jusqu'à `41ffd7c0`). `buildGuard` l'exige donc à nouveau, et un bug connu de `checkedIscIds` tronque
`ISC-50.1` en `ISC-50`, ce qui rend invisible à la garde la preuve outil déjà valide d'ISC-50.1.

ISC-50.1 (ligne ~104) a sa propre preuve outil, déjà ré-ancrée et valide :
- Test : `test/core/utils/mask_sensitive_information_test.dart`, 3/3 vert (Flutter 3.44.8).
- Résultat : `+221777777777 -> +2217******77`, longueur 13 conservée.
- Refs commit : `[@2c090fc]` (ré-ancrage 2026-12-01), `[@53952cf]` (ré-ancrage antérieur).

## Décision Papa (02/12, 12:55)
Papa autorise l'ancrage outil d'ISC-50 sur la preuve outil d'ISC-50.1. Il ne re-signe pas le tick humain.

## Tâche (via ISATool.ts uniquement — jamais d'édition manuelle de l'ISA)

1. Sur `integration/rider-ms-lot-20261129`, utilise `ISATool.ts tick` pour ancrer ISC-50 en citant
   explicitement la preuve d'ISC-50.1 :
   - Test : `test/core/utils/mask_sensitive_information_test.dart`
   - Résultat : `+221777777777 -> +2217******77, longueur 13 conservée`
   - Commit(s) : `@2c090fc` (et `@53952cf` si l'outil demande plusieurs refs)
2. Ajoute dans la section Decisions de l'ISA une ligne :
   `ISC-50 : ancrage outil autorisé par Papa le 02/12, à la place du human-tick (preuve = ISC-50.1 : flutter test mask_sensitive_information_test.dart 3/3 vert, +221777777777 -> +2217******77 longueur 13, [@2c090fc]).`
3. Ne touche à AUCUNE autre case de l'ISA (ni ISC-50.1 lui-même, ni ISC-75, ni ISC-84, ni aucune autre).
4. Ne fabrique aucune preuve. Si tu ne peux pas vérifier toi-même que le test ISC-50.1 est bien vert sur
   le commit cité, ne coche rien et remonte l'écart exact (sans contourner).
5. Après le tick, vérifie si le bug `checkedIscIds` (troncature de `ISC-50.1` en `ISC-50`) bloque encore
   la garde `buildGuard`/préflight sur une opération suivante (par exemple en lançant un `--dry-run` ou
   équivalent si l'outil le permet). Si le bug se manifeste encore, décris l'erreur exacte obtenue —
   ne le contourne pas et n'essaie pas de corriger le bug lui-même, ce n'est pas l'objet de cette tâche.
6. Commit sur `integration/rider-ms-lot-20261129` avec un message clair citant ISC-50 et la preuve
   d'ISC-50.1. Ne pousse rien sur main. Ne merge rien.

## Rapport attendu
- Confirmation du tick ISC-50 via ISATool.ts (ou, si impossible, l'écart exact empêchant le tick).
- SHA du commit produit.
- Statut du bug `checkedIscIds` après le tick (toujours bloquant, ou résolu par cet ancrage).
