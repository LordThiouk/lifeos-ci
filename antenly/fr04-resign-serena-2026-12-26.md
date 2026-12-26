# Serena — re-signature du plan de fr-04 (décisions Papa des 2026-12-25 et 2026-12-26)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
À lancer seulement après la signature de Vera.

## Ta mission : Serena seule (plan, aucun code)
1. Garde-fous, sinon arrêt en `fail` : dépôt propre ; `git diff --name-only ef704936 HEAD` ne liste que
   `MEMORY/WORK/2026-11-02-fr-04-segmentation/fullrun-carry.json` ; dans ce fichier, les étapes 1 et 2 sont `pass` avec un `scope_fp` qui
   commence par `6a464ee6f11d436d`.
2. Relis le plan de l'ISA (faisabilité, dispatch map) face aux critères actuels et à `api/src/antenly_api/segmentation/` et
   `api/src/antenly_api/eval/`.
3. Ajoute une seule entrée datée, 25 lignes au plus, sans case à cocher :
   `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts append <ISA> --section "Decisions" --file /tmp/plan.txt`. Contenu, seulement des faits lus dans le dépôt :
   - ISC-11 (décision Papa du 2026-12-26) : l'écart de 5 points entre stations se juge sur Parole et Musique ensemble ; l'écart classe par
     classe est publié en diagnostic et ne bloque pas ;
   - ISC-2, ISC-3, ISC-5, ISC-10 et ISC-11 se mesurent sur `data/annotation/fr04-lots/manifest-review-750-r2.json` : par défaut pour
     `eval.segmentation`, avec `--manifest` pour `eval.boundaries` ; le manifeste scellé `review-750` ne change pas ;
   - drapeau « voix parlée sur musique » : 46 extraits du split test réécoutés à l'aveugle par Papa le 2026-12-26, réponses figées par empreinte ;
   - le plan reste valable et aucun nouveau travail de build n'est demandé, ou ce qui manque exactement.
4. Commite la seule ISA, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`, message
   `plan(fr-04): mise à jour après les décisions des 2026-12-25 et 2026-12-26`.
5. Plan réellement incohérent avec les critères : verdict `fail`, et dis ce qui manque.

## Interdits
- `ISA.md` se modifie uniquement par la commande du point 3, jamais à la main.
- Ne coche et ne décoche rien : avancement 3/12 (ISC-1, ISC-7, ISC-9), `phase: build` inchangée.
- Aucun intitulé de critère modifié. Aucun fichier de code, de test, de données, de workflow ni `docs/` modifié.
- Ne lis pas et n'évalue pas le split `test` ; aucune mesure, aucun entraînement, aucun téléchargement d'audio.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Ne rouvre aucune décision de Papa. Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis le contrôle du point 1, l'entrée ajoutée et `git diff --stat ef704936`.
