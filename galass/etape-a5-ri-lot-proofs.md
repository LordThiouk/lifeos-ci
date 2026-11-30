# Étape A5 — Rider lot : bugs/test + ISC-22 retiré + caméra/50 (≤10 replace + append Decisions)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.

## Règles

- ISATool `bun` ; `replace` + un `append` Decisions ; **aucun tick** ; **≤ 10 replace**.
- IDs/`progress:`/cases inchangés. Timeout/quota → STOP. `verify` ; mismatch → un `adopt`.

## Remplacements (ordre)

Bugs — « verdict consigné » / preuve e2e manuelle → **« test automatique vert ; déjà vert = OBSOLÈTE ; sinon rouge puis vert »** :

1. ISC-83  
2. ISC-83.2  
3. ISC-84  
4. ANTI-W3B — aligner la preuve sur « test automatique vert nommé » (pas de carry comme preuve) sans cocher.

Caméra / OTP (tableau plan) :

5. ISC-85 — « capture appareil » → **« test automatique vert au SHA d'intégration ou run Artemis 46399940585 »**  
6. ISC-50 — « captures émulateur » → **« lecture du code + test ; preuve assouplie Papa 30/11 »** (ne pas décocher si `[x]`)  
7. ISC-50.1 — si la preuve exige encore un device : noter assouplissement **« flutter test unitaire du masquage OTP »** (texte seulement).

ISC-22 Rider retiré :

8. ISC-22 — marquer clairement **« retiré, décision Papa 30/11 : ISC-22 = Driver seulement »** (ne pas cocher ; pas de human-tick ici).  
9. ISC-22.1 — même marquage **retiré**.

Si ISC-80/81/82 absents de cette ISA Rider : **ne rien inventer**, noter N/A.

## Decisions

`append` :

`Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

Commit `chore(isa): étape A5 preuves bugs + ISC-22 retiré — rider lot`.  
`/tmp/task_done.md` : SHA, verify OK, progress, ID, OK/KO, ambiguës.
