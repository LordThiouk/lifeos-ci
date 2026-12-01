# G1 (backend lot) — fermer Bridge-1, Bridge-2, Bridge-4, ISC-2 (ISATool/bun)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `68325c51d`). ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.
Décision Papa 01/12 00:35 + règle d'assouplissement 30/11 11:07 : preuve = « test automatique vert au SHA d'intégration ou run Artemis 46399940585 ».

## Scope strict
Cocher **uniquement** `Bridge-1`, `Bridge-2`, `Bridge-4`, `ISC-2`. Aucune autre case (ni `ISC-50`, ni notes), aucun `replace`, pas de changement de `phase`.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 68325c51d HEAD`. Sinon STOP.
2. `bun <ISATool.ts> verify <ISA>` (mismatch → **un seul** `adopt`, re-verify ; sinon STOP). Avant : md5 des IDs, `[x]`/`[ ]`, `progress`.
3. Pour Bridge-1, Bridge-2, Bridge-4 : trouver les tests PHPUnit du dépôt qui prouvent le claim (`rg -l` dans `core/tests`) : ordre/affichage des services admin = API (Bridge-1) ; photo d'inscription Driver stockée et visible fiche admin (Bridge-2) ; SMS de validation admin + nouveau statut Driver (Bridge-4). Les rejouer (`cd core && php artisan test <fichiers>`), recopier la ligne de résumé exacte. **Si aucun test ne couvre un claim ou si un test est rouge : ne PAS cocher ce claim**, le dire dans le rapport (ne pas inventer de preuve).
4. ISC-2 : `git diff origin/main...HEAD` ciblé (`rg` sur sélection véhicule / solde / wallet dans le diff : fichiers véhicule, tarification, `wallet`). Cocher seulement si aucune modification de la sélection de véhicule selon le solde n'est introduite ; citer les commandes et leur sortie.
5. `tick --isc <ID> --evidence "<commande → sortie>, tests <fichiers> verts au SHA <HEAD>, run Artemis 46399940585 (règle Papa 30/11)"` pour chaque claim prouvé (≥ 20 caractères).
6. Contrôle : IDs identiques ; exactement N cases `[ ]`→`[x]` (N = nombre prouvé) ; `progress` recalculé ; `verify` OK. Sinon STOP, ne pas pousser.
7. Commit `chore(isa): fermer Bridge-1/2/4 + ISC-2 — backend lot (preuves tests au SHA)`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Aucun secret/IP/token affiché. Pas de code produit modifié. Timeout/quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
1re ligne `{"status":"pass"}` (tous prouvés) ou `{"status":"fail"}` (au moins un non coché). Puis SHA, tests lancés + résumés exacts, claims cochés / non cochés + raison, comptes avant/après. PROUVÉ vs INTERPRÉTÉ.
