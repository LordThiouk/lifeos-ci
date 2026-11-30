# Étape A — Driver MS : lecture d'abord ; replace seulement si tableau

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-driver-multistop/ISA.md`.

## Règles

- ISATool seulement. **`replace`** (+ `append` Decisions) **seulement** si une ligne du tableau « Ce qu'on assouplit » s'applique.
- **Aucun tick**. IDs et `progress:` inchangés.
- Si **rien** du tableau ne s'applique : **ne rien changer**, rapporter « no-op », exit OK sans commit (ou commit vide interdit — simplement ne pas commit).
- Commit éventuel : `chore(isa): étape A assouplissement preuves — driver MS`.

## Avant

`verify` ; progress + liste ID ; lire Bridge-B7 et preuves e2e/côte-à-côte.

## Remplacements possibles (si présents)

1. **Bridge-B7** : « e2e côte à côte / zéro écart golden » → « goldens validés par Papa verts en flutter test à la pointe d'intégration, sans bandeau ; test vert au SHA d'intégration ou Artemis 46399940585 ». **Ne pas cocher**.
2. Toute autre ligne preuve « émulateur / appareil / e2e côte à côte » du tableau → assouplir de même.
3. Si au moins un replace : **Decisions** append  
   `Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

verify ; ID/progress inchangés ; commit+push si changements ; rapport (y compris no-op).
