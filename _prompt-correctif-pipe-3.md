# Correctif pipeline lifeos-ci — passe 3 (un seul lot)

## Contexte
- Dépôt LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (PR #143, brouillon, base `feat/ffmpeg-version-produit`). Passes 1 et 2 déjà poussées, CI « scripts » verte.
- Cas réel : PR antenly #105, ISA `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`, feature F6. F6 ne porte que des preuves humaines hors CI (ISC-18 et ISC-19, directs réels, cochés à la main par Papa le 29/12). Les 3 relecteurs (code-review, Silas, forge-audit) ont rendu PASS, puis `opencode/verify-raw-tests.sh` a mis BLOCK : « aucune commande de test comptée — … (verify-test-cmd absent) » (lignes ~573 et ~609). Run 53084983533.
- Décision de Papa (01/01 07:29) : une feature à preuves humaines seulement doit passer sans commande de test.
- Préférence de Papa : corriger tous les défauts connus du tuyau ensemble, en un seul lot.

## Correctifs demandés (génériques, pas spécifiques à antenly)
1. **Feature à preuves humaines seulement** : si TOUS les ISC de la feature vérifiée sont marqués preuve humaine / hors CI dans l'ISA (lire comment l'ISA fr-01 marque ISC-18/19 et généraliser proprement), la porte des tests bruts ne bloque plus faute de commande : elle enregistre explicitement « 0 commande — feature à preuves humaines seulement » et laisse le verdict du relecteur décider. Si au moins un ISC n'est pas humain et qu'aucune commande n'est déclarée, le BLOCK actuel reste. Ne jamais cocher d'ISC.
2. **Retry « depuis build » à tort** : un échec de max (ou de verify) causé par quota, modèle muet ou délai dépassé, sans verdict, ne doit plus déclencher une relance « depuis build » ; il doit s'arrêter en attente de décision (ou relancer la même étape), jamais rebuild.
3. **PASS effacé** : un échec sans verdict (quota, silence, timeout, annulation) ne doit plus supprimer un fichier de verdict PASS existant sur la branche verify/* ou max/* ; il laisse l'ancien verdict intact et note l'échec à côté.

## Règles
- Ne jamais modifier `models.txt`. Ne pas toucher `tools/annotation-clips` ni `tools/engine-bench`.
- Ajouter un test pour chaque correctif dans `opencode/tests/` et garder tous les tests existants verts (lancer les tests scripts localement dans le run).
- Commits sur cette branche uniquement, push normal, jamais de force-push, jamais sur main, pas de merge.
- Supprimer ce fichier prompt dans le dernier commit.

## Preuves à rendre
- SHA de chaque commit et résumé d'une ligne par correctif.
- Sortie des tests (compteurs pass/fail).
