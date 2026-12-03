# Max (step 7, LECTURE SEULE) — Backend lot client, feature F2

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

Rôle : GO/NO-GO de Max pour la feature **F2** uniquement (ISC-20 à ISC-23.1). Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F2 sont PASS avec rejeu réel (`no_cache=true`) au SHA `3d7dcde` du backend (Rider `94157cd`, Driver `e401734`), et le `files_hash` de F2 n'a pas changé. Les commits postérieurs à `3d7dcde` ne touchent que `docs/BUGS.md` (hors périmètre F2), `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` et `fullrun-carry.json`.

À faire :
1. `git rev-parse HEAD` ; `git diff --stat 3d7dcde..HEAD` : seuls `MEMORY/WORK/**/ISA.md`, `fullrun-carry.json` et `docs/BUGS.md` (hors périmètre F2) peuvent avoir changé ; tout changement de code backend ou dans le périmètre de F2 est BLOCK. Lis l'ISA, extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --feature F2`. Toutes les ISC de F2 doivent être cochées avec une preuve ; les ISC retirées (ISC-30, ISC-30.1, Bridge-3, ISC-10.x, ISC-11.x) ne sont pas jugées ; ISC-50 est humaine (`[scope:human]`), ne la touche pas. Les preuves sur appareil/émulateur (notamment ISC-22, capture appareil ISC-23) ne sont pas rejouables sans émulateur : dis-le dans INTERPRÉTÉ sans fabriquer de verdict et sans toucher aux cases.
2. Rejoue les tests de F2 dans CE job et colle la sortie brute :
   - PHP (`cd core && php artisan test --filter=...`, un filtre par appel, ≤ 90 s, ex. ISC-20 et ISC-20.2) ;
   - Driver (`../extra/Galass_Driver`) : `git -C ../extra/Galass_Driver fetch origin` puis `git -C ../extra/Galass_Driver checkout --detach origin/integration/driver-ms-lot-20261129`, Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul), rejeu d'un fichier de test par appel pour chaque test Flutter cité dans F2 + `flutter test test/goldens` (jamais `--update-goldens`). INTERDIT : `flutter build`/`run`, gradle. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets les arbres propres (`git status --porcelain` vide dans chaque dépôt ; `pubspec.lock` restauré).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
