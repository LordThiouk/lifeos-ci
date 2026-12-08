# Revue lecture seule — lifeos-ci#75 (fr-plan-serena stop/start)

## Cible
- PR : https://github.com/LordThiouk/lifeos-ci/pull/75
- Branche : `cursor/fix-serena-stop-step-618d`
- Tête attendue : `6a9c82d` (`6a9c82d32948407014c11c57240c12cf52dfac09`)
- Fichier sous revue uniquement :
  - `.github/workflows/fr-plan-serena.yml`
- Diff : `git diff origin/main...HEAD -- .github/workflows/fr-plan-serena.yml`

## Interdit (strict)
- Aucune modification, aucun commit, aucun push sur #75 ni ailleurs.
- Aucune fusion. Aucun FullRun Serena/Vera/build.
- Ne pas toucher #40/#41/#50/#52/#53 ni PR lifeos-ci #73.
- Pas de force-push. Pas de push `main`/`master`.
- N'affiche jamais de secret, token, clé.
- N'écris **pas** de fichier `REVIEW-*.md` (ni aucun autre) dans le dépôt.

## Livrable
Affiche uniquement dans la sortie du job (stdout) un compte-rendu Markdown avec :
1. En-tête : PR, branche, SHA tête (confirmation = 6a9c82d)
2. Réponses **PROUVÉ / FAIL / PARTIEL** aux questions ci-dessous, avec preuve (fichier:ligne)
3. Ligne finale seule :
   `VERDICT #75: PASS`
   ou
   `VERDICT #75: FAIL`

Si le temps manque : verdict partiel explicite. **Ne committe rien.**

## Questions obligatoires
1. **`stop_after_step` vaut-il `serena` (pas `"3"`) ?**
   Dans `fr-plan-serena.yml` jobs.run.with, prouver `stop_after_step: "serena"`.

2. **Le préflight reçoit-il `start_step=serena` ?**
   Prouver que `fr-plan-serena.yml` passe `start_step: serena` à `_agent-run.yml`.
   Rappeler que sans `start_step`, `eff_step="${START_STEP:-${CHAIN_PHASE:-$STOP_AFTER_STEP}}"` dans `_agent-run.yml` prendrait `chain_phase: plan` (invalide, préflight 64).

3. **`chain_phase: plan` est-il conservé (inchangé hors start/stop) ?**
   Confirmer que le diff vs main ne change que `stop_after_step` et `start_step`, rien d'autre.

4. **Le motif est-il aligné sur un brick existant ?**
   Comparer à `fr-close-max.yml` qui passe déjà `start_step: max` avec un `chain_phase` distinct.

5. **Push / secrets :** cette PR ne doit toucher aucun secret ni script de push ; confirmer que seul le YAML du brick Serena change.

## Préparation
```bash
git fetch origin cursor/fix-serena-stop-step-618d main
git rev-parse HEAD   # doit être 6a9c82d…
git diff origin/main...HEAD -- .github/workflows/fr-plan-serena.yml
```
