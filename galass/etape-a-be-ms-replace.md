# Étape A — Backend MS : remplacements preuve/statut (PAS de tick)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.

## Règles

- **ISATool seulement** (`LIFEOS/TOOLS/ISATool.ts` via `bun`). Clé stamp = celle déjà présente sur le runner (`ISA_STAMP_KEY` / `.isa-stamp-key`) — ne crée aucune clé.
- Opération autorisée : **`replace`** (+ `append` section Decisions si besoin). **AUCUN `tick` / `untick` / `human-tick`**.
- IDs inchangés. Progress cochées/total **identique** avant/après.
- Si ligne ambiguë : **ne pas toucher**, lister dans le rapport.
- Pas de push `main`, pas de merge, pas de force-push/reset/revert. Pas de secret/token/host staging dans fichiers/logs/rapport.
- Un commit `chore(isa): étape A assouplissement preuves — backend MS`.

## Avant

1. `bun <ISATool> verify <ISA>` — échec → STOP, rapporte.
2. Noter `progress:` et liste des ID ISC (ordre).

## Remplacements (preuve/statut seulement)

Appliquer via `replace` (old exact → new). Chercher les lignes exactes avec `rg` avant chaque replace.

1. **Bridge-F4-1 / Bridge-F4-3** (claims + table) : preuve « ARTEMIS / e2e device / émulateur » → « test automatique vert (flutter test / PHPUnit) au SHA d'intégration, ou run Artemis lot 46399940585 ».
2. **Bridge-F5-2** : marquer clairement **« hors lot (V2), décision Papa 30/11 »** dans le texte de preuve/statut (ID inchangé, case inchangée).
3. **Bridge-F17-3, ISC-F17-4, ISC-F18-2, Anti-F18-1, ISC-F18-1b** : remplacer « cycle e2e / emu-e2e / instrument diag » par « test automatique vert (backend/Rider) au SHA d'intégration ; diag Artemis multistop non livrable produit (Papa 30/11 11:41) ».
4. **ISC-61.1 … ISC-61.7** : ajouter/marquer **« hors lot, décision Papa 30/11 »** dans le texte (cases inchangées).
5. **Lignes déjà `[x]`** qui portent encore « FAILED » (ex. ISC-23), « DEFERRED » (ex. ISC-39), « GO Papa requis » : **effacer** ces vieux marqueurs de statut dans le texte de preuve, sans décocher ni cocher. Ne pas inventer de nouvelle preuve.
6. **Lignes non-ISC** (Deploy chain, N-8, V1 close, hardening 53/59, F9, R8-9, F13-3, plateau 14/30) : marquer **« note, hors progression »** si elles apparaissent comme critères ouverts / notes de suivi ambiguës.
7. **Decisions** — append une ligne :  
   `Papa 30/11 11:07 : preuves émulateur assouplies (test vert au SHA d'intégration ou Artemis 46399940585), pas de bandeau d'arrêts, goldens validés gardés ; diag Artemis multistop non livrable produit (confirmé 11:41).`

**NE PAS toucher** l'ISC-22 / ISC-22.x de cette ISA MS (rollback.sh) — autre critère.

## Après

1. `bun <ISATool> verify <ISA>`.
2. Comparer liste d'ID avant/après (diff vide) et `progress:` inchangé.
3. Commit + push fast-forward sur la branche.
4. Rapport `/tmp/task_done.md` : SHA, verify OK, progress avant/après, ID inchangés, lignes ambiguës non touchées, liste des replace OK/KO.
