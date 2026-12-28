# Vera — re-signature du plan de fr-04 (décisions Papa du 2026-12-28)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Tête attendue : `e164f4e3a3c19632a9ab38ee6f198b8453bc6283`.

## Contexte
Le 2026-12-28, Papa a découpé FR-04 en deux couches : ISC-5, ISC-8 et ISC-10 sont transférés à `2026-12-28-fr-04-couche-2`, ISC-11 est
assoupli après lecture des résultats. La V1 a 9 critères (ISC-1, 2, 3, 7, 9, 11, 12, 13, 14), tous cochés avec preuve. Les signatures
des étapes 1 à 4 du 2026-12-27 ne valent plus.

## Ta mission : Vera seule (audit de structure, aucune édition)
1. Garde-fous : si la tête n'est pas celle attendue ou si le dépôt n'est pas propre, arrête-toi en `fail`.
2. Lance `ISATool.ts verify`, `CheckCompleteness.ts` et `ISAGate.ts --json` (dans `../lifeos/LIFEOS/TOOLS/`, avec `bun`) sur l'ISA. Sorties brutes.
3. Relis les 9 critères et les critères Anti : vérifiable, seuil clair, outil nommé, ancré. Les lignes DROPPED sont des reports décidés.
4. `fail` seulement si un critère est invérifiable : dis lequel. Le reste en remarques. L'assouplissement d'ISC-11 et les reports sont des
   décisions de Papa : signale un risque s'il y en a un, sans les rouvrir.

## Interdits
- Aucune édition de `ISA.md`.
- Ne coche et ne décoche rien : avancement 9/9, `phase: build` inchangée.
- Aucun fichier de code, de test, de données, de workflow ni `docs/` modifié.
- Ne lis pas et n'évalue pas le split `test` ; aucune mesure, aucun entraînement, aucun téléchargement d'audio.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes, le tableau critère par critère et les remarques.
