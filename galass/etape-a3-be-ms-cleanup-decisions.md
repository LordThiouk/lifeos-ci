# Étape A3 — Backend MS : nettoyer FAILED/DEFERRED/GO + notes non-ISC + Decisions (≤10 replace + 1 append)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.

## Règles

- ISATool `bun` ; **`replace`** pour le corps ; **`append`** uniquement pour la ligne Decisions ci-dessous.
- **Aucun tick** ; **≤ 10 replace** (+ 1 append Decisions) ; IDs/`progress:`/cases inchangés.
- Timeout/quota → STOP. `verify` ; si mismatch → un `adopt` puis re-verify.

## Remplacements

Sur les lignes **déjà `[x]`** seulement :

1. Effacer le vieux marqueur **« FAILED »** encore présent (ex. texte ISC-23 coché) — sans inventer de nouvelle preuve.
2. Effacer **« DEFERRED »** / **« DEFERRED-VERIFY »** résiduels sur lignes cochées (ex. ISC-39) si purement statutique.
3. Effacer **« GO Papa requis »** sur lignes **déjà cochées** (ex. ISC-24.1/24.2 cochées) — ne pas toucher les lignes encore `[ ]` qui portent encore GO Papa (ex. ISC-21/22 ouverts).

Lignes **non-ISC** (Deploy chain, N-8, V1 close, hardening 53/59, F9, R8-9, F13-3, plateau 14/30) : si elles apparaissent comme suivi ouvert ambigu → marquer **« note, hors progression »**. Compter chaque replace ; s’arrêter à 10.

**Decisions** — `append` une ligne (section Decisions) :

`Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

Ne pas toucher ISC-22 rollback ouvert, 61.x, F4/F17/F18 (déjà A1/A2).

## Après

Commit `chore(isa): étape A3 cleanup statut + Decisions — backend MS`.  
`/tmp/task_done.md` : SHA, verify OK, progress, ID, replace/append OK/KO, ambiguës.
