# Point complet — ISA fingerprint-engine (diagnostic en LECTURE SEULE)

Dépôt : LordThiouk/antenly. Branche de travail : `isa/fp-engine-2026-12-21` (PR brouillon #101 vers main).
ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md` (23 ISC, anti-critères A1 à A4).
Branche build non mergée : `build/ISA/F0-50925028004` (wave0 du run build-parallel 50925028004, arrêtée à `forge_code` en timeout ; `merge_back` sauté).

## Règles strictes

- LECTURE SEULE : ne modifie AUCUN fichier du dépôt, ne crée aucun fichier suivi, ne fais aucun commit, aucun push, aucun merge, aucun tick d'ISA.
- N'affiche aucun secret, jeton, IP, e-mail ni URL de flux.
- Tout constat doit être prouvé par une sortie d'outil (commande + résultat brut), un fichier:ligne ou un SHA de commit. Ce qui n'est pas prouvé est marqué « NON PROUVÉ ».

## Travail demandé

1. Lis sur la branche courante : `ISA.md`, `fullrun-carry.json`, `PLAN-SERENA-2026-12-21.md`. Note la phase, le progrès, les étapes signées du carry.
2. Fais `git fetch origin`, puis le diff `origin/main...HEAD` : liste les fichiers changés.
3. Inspecte `origin/build/ISA/F0-50925028004` (si elle existe) : `git log --oneline origin/main..origin/build/ISA/F0-50925028004`, `git diff --stat HEAD origin/build/ISA/F0-50925028004`, l'ISA et le carry sur cette branche. Identifie ce que `aditi_ui`, `engineer`, `anvil` et `forge_code` ont construit ou coché avant l'arrêt.
4. Lance les suites de tests existantes du moteur d'empreinte sur la branche courante ET sur un worktree (ou `git show`) de `origin/build/ISA/F0-50925028004` : par exemple `cargo test` dans `engine/`, `uv run pytest engine/tests/`, et les probes `uv run python -m antenly_api.eval.fingerprint ...` citées par l'ISA quand elles existent. Capture les comptes bruts pass/fail/skip. Si une commande ne peut pas tourner, donne la raison exacte.
5. Passe ISC par ISC (ISC-1 à ISC-23) puis anti-critère par anti-critère (A1 à A4) et classe chacun :
   - **FAIT + PROUVÉ** (fichier:ligne + test qui passe, sur la branche de travail),
   - **PARTIEL / SUR BRANCHE BUILD NON MERGÉE** (code ou coche présent seulement sur `build/ISA/F0-50925028004`),
   - **MANQUANT / BLOQUÉ** (avec la cause : mesure sous le seuil, corpus absent, dépendance externe, etc.).
   Vérifie aussi la qualité des preuves : signale toute ISC cochée dont la mesure ne respecte pas son seuil, ou dont le corpus est synthétique alors que l'ISA exige le corpus Antenly.
6. Diagnostique ce qui reste pour finir `build` (récupération éventuelle de la branche build, ISC restantes) puis passer à `verify` (3 rôles par feature) puis `max`.

## Sortie attendue

Termine stdout par un résumé clair en français :
- VERDICT en une phrase ;
- tableau ISC-1..ISC-23 et A1..A4 avec la classe et la preuve ;
- comptes de tests bruts (branche de travail / branche build) ;
- état de la branche build non mergée ;
- liste ordonnée de ce qui manque pour build → verify → max.
Écris ensuite `/tmp/task_done.md` avec une première ligne `{"status":"pass"}` si le diagnostic est complet, sinon `{"status":"fail"}`.
