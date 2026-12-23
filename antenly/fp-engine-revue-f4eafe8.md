# Revue indépendante du moteur d'empreintes — LECTURE SEULE

Dépôt : LordThiouk/antenly. Tête attendue : `f4eafe8cc5aba62c2ec58eb70926d0ed1bdbf6a1`.
Base : `53eb897f8f471f2a63f005b76c7e7b048513f311`. Le diff à revoir est `git diff 53eb897 f4eafe8`
(quatre commits, uniquement `engine/`). Tu n'as pas écrit ce code : cherche à le prendre en défaut.

## Règles strictes (elles priment sur le préambule)

- LECTURE SEULE : aucun fichier créé ou modifié dans le dépôt, aucun commit, push, merge, tick ni PR.
- Compile et travaille hors du dépôt : `export CARGO_TARGET_DIR=/tmp/cible`, copies et essais dans `/tmp/revue`.
  Pour modifier du code dans un essai : `git worktree` interdit, fais `git archive <sha> engine | tar x -C /tmp/revue/<nom>`.
- N'affiche aucun secret, jeton, IP ni e-mail. Aucun workflow à lancer.
- À la fin, `git status --porcelain` doit être vide et `git rev-parse HEAD` inchangé.
- Chaque constat est prouvé par une commande et sa sortie, ou par fichier:ligne. Sinon écris « NON PROUVÉ ».
- Si le temps manque : rends un verdict partiel et liste ce qui n'a pas été vu. Jamais de silence, jamais de PASS par défaut.

## Affirmations à vérifier, pas à croire

1. Les empreintes et le fichier d'index sont identiques octet pour octet à la base, quel que soit le nombre de
   coeurs et le jeu d'instructions (AVX-512, AVX2, portable).
2. Les réponses aux requêtes sont identiques à la base, y compris le candidat, les votes et la marge d'un refus.
3. Les filtres qui écartent des candidats (`votes.rs`, `matching.rs`, `groups.rs`) sont exacts : aucune paire ni
   cellule admissible ne peut être perdue. Refais le raisonnement de chaque borne et cherche un contre-exemple.
4. Le code `unsafe` est correct : bornes, alignement, écritures parallèles disjointes, `set_len`, durées de vie du mmap,
   détection du processeur avant chaque fonction `target_feature`.
5. Un index corrompu ou falsifié donne une erreur, jamais une panique ni une lecture hors limites, dans tous les modes
   (`<audio> <index>`, `--serve`, `--batch`, `--index-info`, `--engine cqt`).
6. Le remplacement d'un index est atomique pour un lecteur en cours, ne laisse pas de fichier temporaire après une erreur,
   et garde permissions et liens symboliques.
7. `engine/tests/test_index_perf.py` mesure vraiment ce qu'il annonce (catalogue, densité, extrapolation, seuils) et
   échouerait si l'ingestion ou les requêtes ralentissaient.

## Travail demandé, dans l'ordre

1. Confirme les SHA et `git diff --stat 53eb897 f4eafe8`. Signale tout chemin hors `engine/` et toute dépendance ajoutée.
2. Relis en entier `extract.rs`, `postings.rs`, `groups.rs`, `votes.rs`, `matching.rs`, puis les changements de `index.rs`,
   `audio.rs`, `main.rs` et des tests.
3. Compile la base et la tête. Compare-les sur un catalogue synthétique d'au moins 200 fichiers de durées variées (dont très
   courts, silence, doublons, extraits décalés) : `cmp` des index, avec `taskset -c 0` et tous les coeurs, puis sortie
   JSON d'au moins 200 requêtes (connues, inconnues, bruitées, vitesse et hauteur modifiées).
4. **Test instable.** Un échec isolé de `cargo test` a été vu une fois sur une autre machine, au premier lancement, puis huit
   passages verts. Le nom du test n'a pas été relevé. Relis chaque test Rust et Python pour trouver ce qui peut dépendre
   du temps, de l'ordre, du parallélisme, d'un nom de fichier temporaire partagé, des droits de l'utilisateur, de la
   mémoire ou d'un reste d'un lancement précédent. Puis lance `cargo test --release` au moins 15 fois : normalement, avec
   `-- --test-threads=1`, et avec deux exécutions du binaire de tests en même temps sous charge. Lance-le aussi une fois en
   version debug. Donne pour chaque échec le nom du test et le message brut. Sans échec, liste les tests suspects et pourquoi.
5. Lance `python3 -m pytest -q -rs engine/tests` (numpy et pytest hors dépôt, par exemple `uv run --no-project --with numpy --with pytest`).
   Donne les comptes bruts et la raison de chaque saut.
6. Juge la maintenabilité : commentaires faux ou dépassés, code mort ajouté, complexité non justifiée, cas non testé.

## Rapport attendu (français, court)

Affiche-le en fin de sortie ET écris-le dans `/tmp/task_done.md`, dont la première ligne est `{"status":"pass"}` si la revue
est complète, sinon `{"status":"fail"}` (ce statut dit si la revue est complète, pas si le code est bon).

- `VERDICT REVUE f4eafe8: APPROUVE`, `APPROUVE AVEC RESERVES` ou `REFUSE`, en une ligne.
- Tableau des 7 affirmations : PROUVÉ, RÉFUTÉ ou NON PROUVÉ, avec la preuve.
- Constats classés BLOQUANT, IMPORTANT, MINEUR : fichier:ligne, scénario concret d'échec, correction proposée.
- Test instable : trouvé ou non, nombre de lancements, suspects.
- Comptes de tests bruts.
- Ce qui n'a pas été vérifié.
