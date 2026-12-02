# Backend lot — ISC-50 : ancrage outil sur la preuve ISC-50.1 du Rider (autorisé par Papa, pas de re-signature)

## Contexte
Sur `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`,
la claim ISC-50 (ligne ~242) est `[x]` mais son tick humain `[scope:human]` est invalide (preuve modifiée
après signature). `buildGuard` l'exige donc à nouveau, et bloque tout verify backend (« claims hors
périmètre gelé : 1 »).

L'ISA backend n'a pas de sous-claim ISC-50.1 propre. Papa autorise d'ancrer ISC-50 (backend) sur la
preuve outil d'ISC-50.1 telle qu'ancrée dans l'ISA **Rider** (dépôt `Galass_Rider`, cloné en extra repo) :
- Dépôt : `Galass_Rider`, branche `integration/rider-ms-lot-20261129`.
- Test : `test/core/utils/mask_sensitive_information_test.dart`, 3/3 vert (Flutter 3.44.8).
- Résultat : `+221777777777 -> +2217******77`, longueur 13 conservée.
- Commit(s) Rider : `@2c090fc` (et `@53952cf`).
- (Si l'ancrage outil ISC-50 côté Rider ou Driver a déjà abouti dans l'intervalle, tu peux aussi citer
  leur propre commit comme preuve supplémentaire — vérifie-le en lisant ces ISA en lecture seule, sans
  les modifier.)

## Décision Papa (02/12, 13:42)
Papa autorise l'ancrage outil d'ISC-50 (backend) sur la preuve outil d'ISC-50.1 du Rider. Il ne re-signe pas.

## Tâche (via ISATool.ts uniquement — jamais d'édition manuelle de l'ISA)

1. Clone/lis `Galass_Rider` (fourni en extra repo) pour vérifier toi-même, en lecture seule, que la
   preuve ISC-50.1 ci-dessus est réelle (test présent, commit(s) cité(s) existants). Si tu ne peux pas
   la vérifier, ne coche rien et remonte l'écart exact.
2. Sur `integration/ms-lot-20261129` (Galass_backend), utilise `ISATool.ts tick` pour ancrer ISC-50
   en citant explicitement cette preuve croisée (dépôt Rider, fichier de test, résultat, commit(s)).
3. Ajoute dans la section Decisions de l'ISA backend une ligne :
   `ISC-50 : ancrage outil sur preuve Rider (Galass_Rider ISC-50.1 : flutter test mask_sensitive_information_test.dart 3/3 vert, +221777777777 -> +2217******77 longueur 13, [@2c090fc]), autorisé par Papa le 02/12, à la place du human-tick.`
4. Ne touche à AUCUNE autre case de l'ISA backend.
5. Ne fabrique aucune preuve.
6. Commit sur `integration/ms-lot-20261129`. Ne pousse rien sur main. Ne merge rien.

## Rapport attendu
- Confirmation du tick ISC-50 via ISATool.ts (ou l'écart exact empêchant le tick).
- SHA du commit produit sur Galass_backend.
