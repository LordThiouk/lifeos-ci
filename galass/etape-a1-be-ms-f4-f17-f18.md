# Étape A1 — Backend MS : preuves Bridge-F4 / F17 / F18 (≤10 replace)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.

## Règles

- ISATool via `bun` uniquement. Clé = `ISA_STAMP_KEY` / `.isa-stamp-key` déjà sur le runner (ne pas créer de clé).
- **`replace` seulement** pour le contenu. **AUCUN `tick` / `untick` / `human-tick`**.
- **≤ 10 `replace`**. Si le budget est atteint : STOP, lister le reste, commit ce qui est fait.
- IDs inchangés. `progress:` cochées/total **identique** avant/après. Cases inchangées.
- Ligne ambiguë : ne pas toucher, lister.
- Pas de push `main`, merge, force-push, reset, revert. Pas de secret/token/host staging dans fichiers/logs/rapport.
- Timeout/quota/« limit reached » → STOP immédiat, rapport, **pas de relance**.

## Précondition stamp

1. `ISATool verify <ISA>`.
2. Si `provenance-mismatch` ou `provenance-missing` : **une seule** fois `ISATool adopt <ISA>` (re-tamponne sans changer le corps), puis `verify` à nouveau. Si encore KO → STOP + rapport (ne pas replace).
3. Noter `progress:` et la liste ordonnée des ID ISC.

## Remplacements (thème preuves e2e/diag → test auto)

Texte cible preuve : **« test automatique vert (PHPUnit / flutter test) au SHA d'intégration »**.  
Pour F17/F18 : ajouter **« ; diag Artemis multistop non livrable produit (Papa 30/11 11:41) »**.

Priorité (Features checkbox d’abord, puis Test Strategy si budget) :

1. Bridge-F4-1 — remplacer preuve « ARTEMIS / e2e / device / émulateur »  
2. Bridge-F4-3 — idem  
3. Bridge-F17-3 — remplacer preuve e2e/cycle Artemis  
4. ISC-F17-4 — remplacer « cycle e2e / emu-e2e »  
5. ISC-F18-2 — remplacer preuve cycle e2e Artemis  
6. Anti-F18-1 — remplacer preuve diag e2e si formulée comme livrable produit  
7. ISC-F18-1b — remplacer preuve instrument diag e2e  

**NE PAS** toucher ISC-22/22.x (rollback), ISC-61.x, Bridge-F5-2, Decisions (jobs A2/A3).

## Après

1. `ISATool verify` OK.  
2. Diff liste ID vide ; `progress:` inchangé.  
3. Un commit : `chore(isa): étape A1 preuves F4/F17/F18 — backend MS`.  
4. `/tmp/task_done.md` : SHA écriture, verify OK, progress avant/après, ID inchangés, replace OK/KO, ambiguës.
