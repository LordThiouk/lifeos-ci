# Étape A — Rider MS : remplacements preuve/statut (PAS de tick)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

## Règles

- ISATool seulement. **`replace`** (+ `append` Decisions). **Aucun tick**.
- IDs et `progress:` inchangés. Ambigu → lister, ne pas toucher.
- Pas main/merge/force-push. Pas de secret/host.
- Commit `chore(isa): étape A assouplissement preuves — rider MS`.

## Avant

`verify` ; noter progress + liste ID.

## Remplacements

1. **Bridge-B7** (claim + table) : « e2e côte à côte / zéro écart golden non accepté » → « goldens validés par Papa verts en flutter test à la pointe d'intégration, sans bandeau ; test automatique vert au SHA d'intégration, ou Artemis 46399940585 ». **Ne pas cocher** Bridge-B7.
2. **Notes / suivis F10, F11, F4-25, F4-26, F4-27** : fermer par texte — F4-26 **retiré** (Papa 27/11) ; F4-27 **validé sans bandeau** ; goldens déjà sur l'intégration.
3. **golden-diff.yml** : marquer **« hors lot »**.
4. **Notes ouvertes F4-28 / F4-29** : régler par texte — preuve déjà en `d26772f0` (ancêtre intégration) ; **ne pas tick** ici.
5. **Decisions** append :  
   `Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

verify ; ID/progress inchangés ; commit+push ; rapport.
