# Max (step 7, LECTURE SEULE) — Backend lot client, feature F1

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

Rôle : GO/NO-GO de Max pour la feature **F1** uniquement (ISC-12 (ISC-10.x et ISC-11.x retirées par Papa)). Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F1 sont PASS avec rejeu réel au SHA `e763c0f` du backend (Rider `4fcf5d8`, Driver `e401734`). Un commit postérieur ne doit toucher que `MEMORY/WORK/**/ISA.md` (et l'état du carry).

À faire :
1. `git rev-parse HEAD` ; `git diff --stat e763c0f..HEAD` : si autre chose que l'ISA ou le carry a changé dans le périmètre de F1, c'est BLOCK. Lis l'ISA, extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --feature F1`. Toutes les ISC de F1 doivent être cochées avec une preuve ; les ISC retirées (ISC-30, ISC-30.1, Bridge-3, ISC-10.x, ISC-11.x) ne sont pas jugées ; ISC-50 est humaine, ne la touche pas.
2. Rejoue les tests de F1 dans CE job et colle la sortie brute : PHP (`cd core && php artisan test --filter=...`, un filtre par appel, ≤ 90 s) ; pour une ISC enfant Flutter, `git -C ../extra/<repo> fetch origin` puis `checkout --detach origin/integration/<rider|driver>-ms-lot-20261129`, Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul), un fichier de test par appel. INTERDIT : `flutter build`/`run`, gradle, `--update-goldens`. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets les arbres propres (`git status --porcelain` vide dans chaque dépôt).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
