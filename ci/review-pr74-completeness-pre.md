# Revue lecture seule — lifeos-ci#74 (fr-completeness-pre)

## Cible
- PR : https://github.com/LordThiouk/lifeos-ci/pull/74
- Branche : `cursor/fr-completeness-pre-618d`
- Tête attendue : `6e8b400` (`6e8b400f19b72d8572ca512646b86a909c3f5e76`)
- Fichiers sous revue uniquement :
  - `.github/workflows/fr-completeness-pre.yml`
  - `opencode/sign-completeness-pre.mjs`
- Diff : `git diff origin/main...HEAD --` ces deux chemins

## Interdit (strict)
- Aucune modification, aucun commit, aucun push sur #74 ni ailleurs.
- Aucune fusion. Aucun FullRun. Aucun `fr-completeness-pre`, `opencode-fullrun`, vera, build.
- Aucun task.yml sur les branches ISA antenly #52/#53. Ne pas toucher #40/#41/capture.yml.
- Pas de force-push. Pas de push `main`/`master`.
- N'affiche jamais de secret, token, clé hex, ni `ISA_STAMP_KEY` / `CI_TOKEN` (valeur).
- N'écris **pas** de fichier `REVIEW-*.md` (ni aucun autre) dans le dépôt.

## Livrable
Affiche uniquement dans la sortie du job (stdout) un compte-rendu Markdown avec :
1. En-tête : PR, branche, SHA tête (confirmation = 6e8b400)
2. Réponses **PROUVÉ / FAIL / PARTIEL** aux 5 questions ci-dessous, avec preuve (fichier:ligne ou commande)
3. Ligne finale seule :
   `VERDICT #74: PASS`
   ou
   `VERDICT #74: FAIL`

Si le temps manque : verdict partiel explicite. **Ne committe rien.**

## Questions obligatoires
1. **Échec CheckCompleteness empêche-t-il la signature ?**
   Le job doit appeler `CheckCompleteness.ts` et, si exit ≠ 0 (notamment 2), quitter avant
   `sign-completeness-pre.mjs` / avant tout `git commit` du carry. Prouver via le YAML.

2. **La signature de l'étape 1 est-elle relue par la porte FullRun ?**
   L'outil écrit-il `fullrun-carry.json` via `FullRunCarry.exportCarry` (HMAC + step `"1"`) ?
   Confirmer (en lisant le helper + éventuellement `lifeos/LIFEOS/TOOLS/FullRunCarry.ts`) que
   `proveStart` / `importCarry` / `recheckCompleteness` relisent l'étape 1 (et rejouent
   CheckCompleteness à la reprise). Dire si un carry step 1 ainsi signé ouvre la suite (vera)
   côté porte, sous réserve du rejeu completeness.

3. **Un carry déjà signé garde-t-il ses autres étapes ?**
   `sign-completeness-pre.mjs` doit fusionner via `readAllSignedSteps` puis n'écraser que `"1"`,
   en conservant 2…7 déjà présents. Prouver dans le helper.

4. **Push sans force, branche de travail seulement ?**
   - refus explicite de `main`/`master` (et idéalement autres refs interdites) ;
   - `git push` sans `--force` / `--force-with-lease` ;
   - destination `HEAD:refs/heads/$IN_BRANCH` uniquement.

5. **Un secret peut-il apparaître dans les logs ?**
   Vérifier : masquage `::add-mask::` de l'auth basic ; pas de `echo` de `CI_TOKEN` /
   `ISA_STAMP_KEY` / contenu de `.isa-stamp-key` ; clé écrite sous umask 077 hors worktree
   agent ; pas de dump du carry avec secret. Signaler tout risque résiduel (sans valeur).

## Préparation
```bash
git fetch origin cursor/fr-completeness-pre-618d main
git rev-parse HEAD   # doit être 6e8b400…
git diff --stat origin/main...HEAD
```
