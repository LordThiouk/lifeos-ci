# Étape A8 — Driver MS : Bridge-B7 seulement si besoin (lecture d’abord, ≤10 replace)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-driver-multistop/ISA.md`.

## Règles

- ISATool `bun` ; **`replace` seulement** si nécessaire ; **aucun tick** ; **≤ 10 replace**.
- **Lecture d’abord** : si aucune ligne du tableau d’assouplissement (Bridge-B7 « e2e côte à côte / zéro écart ») n’est présente ou si le texte est déjà assoupli → **0 replace**, rapport « rien à changer », **pas de commit vide**.
- IDs/`progress:`/cases inchangés. Timeout/quota → STOP. `verify` ; mismatch → un `adopt` seulement si un replace/append suit.

## Remplacements éventuels

1. **Bridge-B7** Features : « e2e … côte à côte / zéro écart » → **« goldens validés par Papa verts en flutter test à la pointe d'intégration, sans bandeau »**.
2. Test Strategy Bridge-B7 si encore ARTEMIS-only device.

Si un replace a été fait, `append` Decisions :

`Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

Sinon : pas d’append.

## Après

Si écriture : commit `chore(isa): étape A8 Bridge-B7 — driver MS`.  
Sinon : `task_done` avec SHA tip lu, verify OK, « 0 replace ».  
Toujours : progress/ID inchangés, ambiguës listées.
