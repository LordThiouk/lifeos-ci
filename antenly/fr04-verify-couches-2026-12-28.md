# FR-04 V1 — verify (code-review, Silas, Forge), lecture seule, 2026-12-28

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Tu tiens ton seul rôle : revue de code, sécurité (Silas) ou audit croisé (Forge).

## Contexte (décisions de Papa du 2026-12-28, à ne pas rouvrir)
- V1 : 9 critères (ISC-1, 2, 3, 7, 9, 11, 12, 13, 14), tous cochés. ISC-5, ISC-8 et ISC-10 sont transférés à `2026-12-28-fr-04-couche-2`.
- ISC-11 a été assoupli après lecture des résultats ; l'évaluateur n'a pas été modifié et affiche encore NON_JUGEABLE au global.
- Les preuves d'ISC-2, 3, 11, 13 (fichiers d'entraînement) et 14 viennent de la mesure privée `lifeos-ci` 52236324930 (corpus privé, non
  rejouable ici). Vérifie que le code, les tests et les textes de preuve sont cohérents avec elle ; ne la relance pas.

## Ce qui est demandé
1. Lance depuis `api/` : `uv sync` puis `uv run pytest tests/segmentation -q`.
2. Juge les 9 critères V1 sur le code, les tests et les preuves. Signale tout écart entre le texte d'un critère et ce que le code fait.
3. `fail` seulement pour un défaut bloquant réel (critère V1 non tenu, faille, preuve fausse). Le reste en remarques.

## Interdits
Aucune modification, aucun commit, aucun push, aucune coche. Ne lis pas et n'évalue pas le split `test`, aucun entraînement ni
téléchargement d'audio. Aucun secret, jeton, adresse IP ou e-mail dans les sorties.
