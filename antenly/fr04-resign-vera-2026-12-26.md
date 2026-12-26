# Vera — re-signature du plan de fr-04 (décisions Papa des 2026-12-25 et 2026-12-26)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Tête attendue : `0ea445a7cfc65e7872a2b57c75bfeb8ab0a7de81`.

## Contexte
Papa a reformulé ISC-5 et ISC-10 (2026-12-25), mis ISC-6 en phase 2, puis fixé les seuils v1 d'ISC-2, ISC-3, ISC-5 et ISC-11 (2026-12-26).
Le même jour, il a précisé qu'ISC-11 juge l'écart entre stations sur Parole et Musique ensemble, et le manifeste d'ISC-5.
L'empreinte des critères a changé : les signatures des étapes 1 à 3 du 2026-12-21 ne valent plus.

## Ta mission : Vera seule (audit de structure, aucune édition)
1. Garde-fous : si la tête n'est pas `0ea445a7` ou si le dépôt n'est pas propre, arrête-toi en `fail`.
2. Lance `ISATool.ts verify`, `CheckCompleteness.ts` et `ISAGate.ts --json` (dans `../lifeos/LIFEOS/TOOLS/`, avec `bun`) sur l'ISA. Sorties brutes.
3. Relis ISC-1 à ISC-12 et les critères Anti : vérifiable, seuil clair, outil nommé, ancré. Contrôle surtout ISC-2, ISC-3, ISC-5, ISC-10 et
   ISC-11 et leur cohérence avec les deux décisions du 2026-12-26, qui priment sur les seuils antérieurs. ISC-4, ISC-6 et ISC-12 sont en phase 2.
4. `fail` seulement si un critère est invérifiable : dis lequel. Le reste en remarques.

## Interdits
- Aucune édition de `ISA.md`.
- Ne coche et ne décoche rien : avancement 3/12 (ISC-1, ISC-7, ISC-9), `phase: build` inchangée.
- Aucun intitulé de critère modifié. Aucun fichier de code, de test, de données, de workflow ni `docs/` modifié.
- Ne lis pas et n'évalue pas le split `test` ; aucune mesure, aucun entraînement, aucun téléchargement d'audio.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Ne rouvre aucune décision de Papa. Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes, le tableau critère par critère et les remarques.
