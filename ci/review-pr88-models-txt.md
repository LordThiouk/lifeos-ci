# Revue lecture seule — lifeos-ci#88 (models.txt chaîne secours)

## Cible
- PR : https://github.com/LordThiouk/lifeos-ci/pull/88
- Branche : `cursor/models-txt-refresh-140c`
- Tête attendue : `51178b4` (`51178b4a9ce52242070f5a1823ab34a047dedc89`)
- Fichiers sous revue :
  - `models.txt`
  - `.github/workflows/opencode-fullrun.yml`
  - `.github/workflows/inventory-opencode-free-models.yml`
  - `opencode/run-fullrun.sh`
  - `opencode/tests/agent-run-silence-test.sh`
- Diff : `git diff origin/main...HEAD -- models.txt .github/workflows/opencode-fullrun.yml .github/workflows/inventory-opencode-free-models.yml opencode/run-fullrun.sh opencode/tests/agent-run-silence-test.sh`

## Interdit (strict)
- Aucune modification, aucun commit, aucun push sur #88 ni ailleurs.
- Aucune fusion. Aucun FullRun Serena/Vera/build.
- Pas de force-push. Pas de push `main`/`master`.
- N'affiche jamais de secret, token, clé.
- N'écris **pas** de fichier `REVIEW-*.md` (ni aucun autre) dans le dépôt.

## Livrable
Affiche uniquement dans la sortie du job (stdout) un compte-rendu Markdown avec :
1. En-tête : PR, branche, SHA tête (confirmation = 51178b4)
2. Réponses **PROUVÉ / FAIL / PARTIEL** aux questions ci-dessous, avec preuve (fichier:ligne)
3. Ligne finale seule :
   `VERDICT #88: PASS`
   ou
   `VERDICT #88: FAIL`

Si le temps manque : verdict partiel explicite. **Ne committe rien.**

## Questions obligatoires
1. **Défaut inchangé ?**
   Prouver que la première entrée non commentée de `models.txt` reste `opencode/deepseek-v4.1-flash-free`.

2. **Chaîne de secours attendue ?**
   Après deepseek, prouver l'ordre : `subq-savant-1.4-free` → `seaglass-alpha-free` → `mimo-v2.6-flash-free` → `nemotron-3.5-super-vl-free` → `big-pickle`, puis les autres OK.

3. **Retraits / unavailable ?**
   Confirmer que `beam-free`, `flint-40b-free`, `tidepool-alpha-free` ne figurent plus comme entrées actives.

4. **big-pickle admis ?**
   Prouver l'exception `opencode/big-pickle` dans **les trois** validations : `opencode-fullrun.yml` (garde workflow), `opencode/quota.sh`, et `opencode/run-fullrun.sh` (chaîne `OC_MODEL_CHAIN`, plus seulement `*-free`). FAIL si `run-fullrun.sh` refuse encore big-pickle (exit 90).

5. **Sonde inventaire ?**
   Confirmer que `inventory-opencode-free-models.yml` est cohérent avec le rafraîchissement (pas de régression évidente vs main).

6. **Push / secrets :** cette PR ne doit pas introduire de secret ; confirmer que le diff ne touche que modèles / workflows / tests liés.

## Préparation
```bash
git fetch origin cursor/models-txt-refresh-140c main
git rev-parse HEAD   # doit être 51178b4…
git diff origin/main...HEAD -- models.txt .github/workflows/opencode-fullrun.yml .github/workflows/inventory-opencode-free-models.yml opencode/run-fullrun.sh opencode/tests/agent-run-silence-test.sh
```
