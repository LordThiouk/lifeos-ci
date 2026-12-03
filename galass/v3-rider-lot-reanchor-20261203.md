# Ré-ancrage des preuves — Rider lot client (2026-12-03)

Dépôt `Galass_Rider`, branche `integration/rider-ms-lot-20261129`. ISA unique : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`. Ne touche JAMAIS `MEMORY/WORK/20261006-galass-rider-multistop/` (ni ISA ni carry).

## Contexte
22 cases cochées, environ 21 périmées. Doute : l'étape 4 (build) du carry peut ne pas être signée. Si le préflight refuse la phase build, rapporte la sortie exacte et arrête-toi : aucun contournement, aucun commit.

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

## Spécifique Rider
- Avant tout : `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` ; note le code et la porte. Si code ≠ 0 pour la phase build, STOP (rapport fail avec la sortie).
- Goldens d'abord : `flutter test test/goldens` (un fichier par appel si besoin). Rouges = AUCUN tick des ISC qui en dépendent, et rapport fail partiel.
- Puis chaque ISC listée par le préflight, avec la commande de sa ligne de preuve actuelle, rejouée ici.
- Note dans le rapport l'état de l'étape 4 du carry (signée / non signée / périmée) tel que le préflight l'indique.

