# Étape A6 — Rider MS : Bridge-B7 + notes F10/F11/F4 + golden-diff (≤10 replace + append Decisions)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

## Règles

- ISATool `bun` ; `replace` + un `append` Decisions ; **aucun tick** ; **≤ 10 replace**.
- IDs/`progress:`/cases inchangés. Timeout/quota → STOP. `verify` ; mismatch → un `adopt`.

## Remplacements

1. **Bridge-B7** (Features + éventuellement Test Strategy) : « e2e côte à côte / zéro écart » → **« goldens validés par Papa verts en flutter test à la pointe d'intégration, sans bandeau »**.

Notes / suivis (texte seulement, **ne pas cocher** de case ouverte pour « fermer ») :

2–3. Section **F10** / note **F11** : ajouter marquage **« fermée par texte, décision Papa 30/11 (assouplissement preuves) »** si encore présentées comme ouvertes.
4. **F4-26** : confirmer/compléter **« RETIRÉ Papa 27/11 »** si une note ouverte reste.
5. **F4-27** : ajouter **« validé sans bandeau (Papa 27/11) »** si preuve encore formulée e2e device.
6. **golden-diff.yml** (Remaining / note dispatch) → **« hors lot, décision Papa 30/11 »**.
7–8. Notes ouvertes **F4-28 / F4-29** : marquer **« réglées — preuve déjà en d26772f0 (ancêtre intégration) »** sans cocher/décocher les cases déjà `[x]`.

Budget : s’arrêter à 10. Ambiguës → lister.

## Decisions

`append` :

`Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

Commit `chore(isa): étape A6 Bridge-B7 + notes F10/F11 — rider MS`.  
`/tmp/task_done.md` : SHA, verify OK, progress, ID, OK/KO, ambiguës.
