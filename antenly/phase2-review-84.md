# Revue lecture seule — antenly#84 (hub Phase 2 nettoyé)

## Cible
- PR : https://github.com/LordThiouk/antenly/pull/84
- Branche : `cursor/antenly-phase2-r1-graph-618d`
- Tête attendue : `86687da` (`86687daf6fc4d5d4a057b066cc564dec1a70090f`)
- Base : `main` @ `f916a80` (`Inventaire : mesures du run 47870349881 (#48)`)

## Interdit (strict)
- Aucune modification, aucun commit, aucun push sur la branche #84 ni ailleurs.
- Aucune fusion. Aucun FullRun. Aucun force-push. Aucun push sur `main`/`master`.
- N'affiche jamais de secret, clé hex, ni `ISA_STAMP_KEY`.
- N'écris **pas** de fichier `REVIEW-*.md` (ni aucun autre) dans le dépôt antenly.

## Livrable
Affiche uniquement dans la sortie du job (stdout) un compte-rendu Markdown avec :
1. En-tête : PR, branche, SHA tête revue (et confirmation = 86687da), base main SHA
2. Checklist 1–6 avec PROUVÉ/FAIL + preuve (commande + résultat)
3. Ligne finale seule :
   `VERDICT #84: PASS`
   ou
   `VERDICT #84: FAIL`

Si le temps manque : verdict partiel explicite, jamais silence. **Ne committe rien.**

## Critères
1. `git diff --name-only origin/main...HEAD` = exactement ces 6 chemins, rien d'autre :
   - docs/WORK/phase2-2026-12-07/PLAN.md
   - docs/WORK/phase2-2026-12-07/VAGUES.md
   - docs/WORK/phase2-2026-12-07/R4a-ordre.tsv
   - docs/WORK/phase2-2026-12-07/R4a-topo.py
   - docs/isa-graph.md
   - docs/isa-graph.tsv
2. Aucun prompt, compte rendu de run, patch, ni copie `isa-graph-avant` dans ce diff.
3. Contenu des 6 fichiers **identique** à `b42f37d` (`git diff --quiet b42f37d HEAD -- <fichier>` pour chacun).
4. `R4a-topo.py` ne lit que `docs/isa-graph.tsv` et `docs/isa-graph.md` (écrit `R4a-ordre.tsv`). Relancer depuis la racine ; l'ordre produit doit correspondre à `R4a-ordre.tsv` présent (diff vide). Remettre le worktree propre sans commit si tu as réécrit le fichier (contenu identique = OK).
5. `gitleaks` sur le diff contre main : aucun secret.
6. Note **sans corriger** : PLAN.md et VAGUES.md datent du 7/12 et disent encore que #48 n'est pas prête ; #48 est fusionnée dans main à `f916a80`. Dire si ce décalage **empêche** la fusion du plan (oui/non + une phrase).

## Préparation
```bash
git fetch origin cursor/antenly-phase2-r1-graph-618d main
git rev-parse HEAD   # doit être 86687da…
git rev-parse origin/main  # doit être f916a80…
```
