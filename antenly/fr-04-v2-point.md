# Point complet — ISA fr-04-segmentation (diagnostic en LECTURE SEULE)

Dépôt : LordThiouk/antenly. Branche de travail : `isa/fr-04-v2-2026-12-21` (PR brouillon #100 vers main).
ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` (12 ISC, anti-critères A1 à A3, une seule feature F0).

## Règles strictes

- LECTURE SEULE : ne modifie AUCUN fichier du dépôt, ne crée aucun fichier suivi, ne fais aucun commit, aucun push, aucun merge, aucun tick d'ISA.
- N'affiche aucun secret, jeton, IP, e-mail ni URL de flux.
- Tout constat doit être prouvé par une sortie d'outil (commande + résultat brut), un fichier:ligne ou un SHA de commit. Ce qui n'est pas prouvé est marqué « NON PROUVÉ ».

## Contexte connu (à vérifier, pas à croire)

- `verify-parallel` (run lifeos-ci 50932378768) a échoué : les 3 rôles de F0 ont été bloqués au préflight, `code=4 claims ouvertes hors périmètre gelé à l'ouverture de verify ou après` (8 claims ouvertes à cocher).
- Le retry build F0 tentative 1 (run 50932788550) a vu `aditi_ui` et `anvil` annulés par la concurrence ; la tentative 2 (run 50934530213) a tout sauté.

## Travail demandé

1. Lis sur la branche courante : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`, `fullrun-carry.json`, `COMPLETENESS.yml`, et `PLAN.md` (ou tout plan Serena présent dans ce dossier). Note la phase, le progrès, les étapes signées du carry.
2. Fais `git fetch origin`, puis le diff `origin/main...HEAD` : liste les fichiers changés et résume ce que le build a produit.
3. Lance les suites de tests existantes de fr-04-segmentation, par exemple :
   - `uv run --project api pytest api/tests/segmentation/ -q`
   - `python3 scripts/check/fr04_threshold_state.py`
   - les probes de la Test Strategy : `uv run python -m antenly_api.eval.segmentation --split=test`, `--per-class`, `--lang=wo`, `--overlap-flag`, `--per-class --per-station`, `--boundary-p95`, `uv run python -m antenly_api.eval.boundaries --tolerance=2s`, `uv run python -m antenly_api.eval.emission_type` (depuis `api/` si besoin).
   Capture les comptes bruts pass/fail/skip et les métriques mesurées face aux seuils. Si une commande ne peut pas tourner (corpus absent, option inexistante), donne la raison exacte.
4. Passe ISC par ISC (ISC-1 à ISC-12) puis anti-critère par anti-critère (A1 à A3) et classe chacun :
   - **FAIT + PROUVÉ** (fichier:ligne + test ou mesure qui passe),
   - **PARTIEL**,
   - **MANQUANT / BLOQUÉ** (avec la cause : mesure sous le seuil, corpus ou labels absents, dépendance externe, etc.).
   Vérifie la qualité des preuves : signale toute ISC cochée dont la preuve ne respecte pas son seuil ou son corpus exigé. Liste les claims encore ouvertes (ISC, anti-critères, Remaining Work) qui expliquent le blocage `code=4` de verify.
5. Diagnostique ce qui reste avant que `verify` (3 rôles par feature), puis `max`, puis `max-global` puissent passer.

## Sortie attendue

Termine stdout par un résumé clair en français :
- VERDICT en une phrase ;
- tableau ISC-1..ISC-12 et A1..A3 avec la classe et la preuve ;
- comptes de tests bruts et métriques mesurées ;
- claims ouvertes qui bloquent verify ;
- liste ordonnée de ce qui manque pour verify → max → max-global.
Écris ensuite `/tmp/task_done.md` avec une première ligne `{"status":"pass"}` si le diagnostic est complet, sinon `{"status":"fail"}`.
