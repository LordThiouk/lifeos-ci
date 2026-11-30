# Étape A4 — Backend lot : preuves caméra/Bridge + ISC-22 Driver (≤10 replace + append Decisions)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Règles

- ISATool `bun` ; `replace` + **un** `append` Decisions ; **aucun tick** ; **≤ 10 replace**.
- IDs/`progress:`/cases inchangés. Timeout/quota → STOP. `verify` ; mismatch → un `adopt`.

## Remplacements (Features d’abord)

Preuve cible (caméra / appareil / émulateur) → **« test automatique vert au SHA d'intégration ou run Artemis 46399940585 »** :

1. ISC-21  
2. ISC-21.1  
3. ISC-21.2  
4. ISC-21.3  
5. ISC-21.4  
6. ISC-85 (une seule occurrence Features ; s’il y a doublon ambigu plus bas, **ne pas toucher** le doublon, le lister)  
7. Bridge-1  
8. Bridge-2  
9. Bridge-4  

10. **ISC-22** et/ou **ISC-22.1** : remplacer **« Rider et Driver »** / **« Rider+Driver »** par **« Driver »** dans le libellé de preuve (ID inchangé). Si une seule replace restante, prioriser ISC-22 Features ; lister ISC-22.1 si non fait.

**Ne pas** toucher l’ISC-22 de l’ISA multistop backend (autre fichier).

## Decisions

`append` :

`Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

## Après

Commit `chore(isa): étape A4 preuves lot + ISC-22 Driver — backend lot`.  
`/tmp/task_done.md` : SHA, verify OK, progress, ID, OK/KO, ambiguës (dont éventuel doublon ISC-85).
