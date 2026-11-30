# Étape A7 — Driver lot : caméra/bugs/Bridge + ISC-22 Driver (≤10 replace + append Decisions)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Règles

- ISATool `bun` ; `replace` + un `append` Decisions ; **aucun tick** ; **≤ 10 replace**.
- IDs/`progress:`/cases inchangés. Timeout/quota → STOP. `verify` ; mismatch → un `adopt`.

## Remplacements (Features d’abord ; max 10)

Preuve appareil/émulateur → **« test automatique vert au SHA d'intégration ou run Artemis 46399940585 »** :

1. ISC-21  
2. ISC-21.1  
3. ISC-21.2  
4. ISC-21.3  
5. ISC-21.4  

Bugs — « verdict consigné » → **« test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert »** :

6. ISC-80  
7. ISC-81  
8. ISC-82  
9. ISC-82.1 (si présent et texte « verdict »)

Si budget reste :

- ISC-50 / ISC-50.1 selon tableau (captures → lecture code + test / flutter test masquage).  
- Bridge-2 / Bridge-4 (et Bridge-1 s’il existe) : preuve e2e → test API / Artemis L5.  
- **ISC-22 / ISC-22.1** : « Rider et Driver » → **« Driver »** (même si déjà `[x]` — texte seulement).

Prioriser dans l’ordre ci-dessus ; lister ce qui dépasse 10.

## Decisions

`append` :

`Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

Commit `chore(isa): étape A7 preuves lot — driver lot`.  
`/tmp/task_done.md` : SHA, verify OK, progress, ID, OK/KO, ambiguës + non faits faute de budget.
