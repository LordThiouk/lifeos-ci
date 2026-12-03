# Ré-ancrage des preuves — Backend lot client (2026-12-03)

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`. ISA unique : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Ne lis ni ne modifie le dossier ISA multistop.

## Contexte
57 cases cochées, environ 53 périmées. Papa a retiré ISC-30, ISC-30.1 et Bridge-3 : ces trois lignes n'ont jamais été ré-ancrées après leur retrait (traite-les comme demandé par le préflight, sans les décocher ni les supprimer). ISC-30.2 est gardée et se ré-ancre normalement.

## Interdits (absolus)
- Rien n'est modifié hors de l'`ISA.md` visé. Aucun code (`lib/`, `test/`, `app/`, `ios/`, `android/`, `pubspec*`, `composer*`…), aucun autre fichier, aucun autre dossier ISA.
- L'ISA n'est modifiée QUE via `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts <verbe> …` (une commande par appel, sans `;` `&` `|`). Aucune édition manuelle.
- Aucun tick sans preuve rejouée DANS CE JOB (commande exécutée ici, résultat mesuré ici). Test rouge ou non rejouable = aucun tick, listé dans le rapport.
- ISC-50 est `[scope:human]` : ne pas y toucher. Aucune case décochée, aucune ISC retirée ni renommée.
- Pas de `flutter build`, `flutter run`, ni gradle. Goldens = `flutter test test/goldens` uniquement, JAMAIS `--update-goldens`.
- Pas de checkout de `main`, pas de merge, pas de force-push, pas de `git reset`, pas de `git revert`. Aucun push (le workflow pousse et signe).
- Ne jamais lire `evidence/`, `kuna_*.c`, `match_*.md`. Ne jamais utiliser `HF_TOKEN`. Aucun secret ni IP affiché.
- Une commande bash ne doit JAMAIS dépasser 90 s (coupe-circuit silence 180 s) : découpe en appels courts (clone seul, `pub get` seul, un fichier de test par appel).
- Timeout ou quota = arrêt propre : écris le rapport avec ce qui est fait, sans rien inventer.

## Déroulé commun
1. `git rev-parse HEAD`, `git status --porcelain` (doit être vide). Lis l'ISA en entier. Note le HEAD (sha7) : c'est le sha d'ancrage.
2. Flutter 3.44.8 HORS dépôt : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` (seul), puis `export PATH=/tmp/fm/flutter/bin:$PATH && flutter pub get` (seul). Après chaque série de tests, remets l'arbre propre (`git checkout -- pubspec.lock` si modifié ; supprime les fichiers non suivis générés, jamais dans `MEMORY/`). `git status --porcelain` doit être vide avant chaque tick.
3. `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --next code-reviewer --details` : la liste des ISC périmées/sans `[@sha]` qu'il imprime FAIT FOI. Traite exactement ces ISC (et seulement elles).
4. Un tick par ISC : `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick <ISA> --isc ISC-x --evidence "<commande> -> N/N PASS au HEAD <sha7>"` (≥ 20 caractères, résultat mesuré dans ce job). Regrouper les ISC qui partagent un même fichier de test est permis, mais un tick par ISC.
5. `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify <ISA>` : le nombre de cases doit rester identique à celui du départ.
6. Commit du SEUL `ISA.md` (message `chore(isa): ré-ancrage des preuves au HEAD <sha7>`), SANS push : le workflow pousse et signe le carry. Aucun autre commit.
7. Relance le préflight de l'étape 3 : il doit annoncer 0 périmée / 0 sans [@sha]. Sinon rapporte la sortie exacte, sans contournement.

## Rapport `/tmp/task_done.md`
- Première ligne : `{"status":"pass"}` seulement si l'étape 7 est verte, sinon `{"status":"fail"}`.
- Tableau `ISC | commande | résultat | ré-ancrée (oui/non)`.
- Sections PROUVÉ (mesuré dans ce job) vs INTERPRÉTÉ (déduit, non rejoué).
- SHA de départ, SHA du commit, sortie du préflight final.
- Dernière ligne : `VERDICT: PASS` ou `VERDICT: FAIL`, cohérente avec la première.

## Spécifique Backend
- Dépôts additionnels disponibles en lecture : `../extra/Galass_Rider` et `../extra/Galass_Driver`. Pour rejouer les ISC enfants qui y renvoient : `git -C ../extra/<repo> fetch origin` (court) puis `git -C ../extra/<repo> checkout --detach origin/integration/rider-ms-lot-20261129` (Rider) ou `origin/integration/driver-ms-lot-20261129` (Driver). Rejoue leurs tests SANS les modifier ; remets l'arbre propre ensuite (`git status --porcelain` vide dans chaque extra). Le sha7 cité dans l'evidence est celui du dépôt où la commande a tourné, nommé (`Rider@<sha7>`).
- Côté PHP : rejoue la commande `php artisan test …` citée dans la ligne de preuve de l'ISC (un filtre ou un fichier par appel, ≤ 90 s). Si l'environnement PHP/BDD ne permet pas de la rejouer, aucun tick et c'est écrit dans le rapport (INTERPRÉTÉ).
- ISC-30, ISC-30.1, Bridge-3 (retirées par Papa) : ne les ré-ancre que si le préflight les liste et que leur ligne de preuve est vérifiable ; sinon rapporte-les telles quelles, sans les modifier.
- ISC-21 (deploy-prod) et ISC-39 / 39.1 / 39.2 (staging STOP_COMPLETED), si présentes et ouvertes : ne pas les cocher.

