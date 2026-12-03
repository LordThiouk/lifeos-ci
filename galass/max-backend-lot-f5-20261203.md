# Max (step 7, LECTURE SEULE) — Backend lot client, feature F5

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

Rôle : GO/NO-GO de Max pour la feature **F5** uniquement (ISC-51 à ISC-53 ; ISC-50 humaine `[scope:human]`). Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F5 sont PASS avec rejeu réel (`no_cache=true`) au SHA `3d7dcde` du backend (Rider `94157cd`, Driver `e401734`), et le `files_hash` de F5 n'a pas changé. Les commits postérieurs à `3d7dcde` ne touchent que `docs/BUGS.md` (hors périmètre F5), `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` et `fullrun-carry.json`.

À faire :
1. `git rev-parse HEAD` ; `git diff --stat 3d7dcde..HEAD` : seuls `MEMORY/WORK/**/ISA.md`, `fullrun-carry.json` et `docs/BUGS.md` (hors périmètre F5) peuvent avoir changé ; tout changement de code backend ou dans le périmètre de F5 est BLOCK. Lis l'ISA, extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --feature F5`. Les ISC de F5 doivent être cochées avec une preuve ; ISC-50 est humaine (`[scope:human]`), ne la touche pas ; les ISC retirées (ISC-30, ISC-30.1, Bridge-3, ISC-10.x, ISC-11.x) ne sont pas jugées.
2. Rejoue les tests de F5 dans CE job et colle la sortie brute :
   - `git -C ../extra/Galass_Rider fetch origin` puis `checkout --detach origin/integration/rider-ms-lot-20261129` ;
   - `git -C ../extra/Galass_Driver fetch origin` puis `checkout --detach origin/integration/driver-ms-lot-20261129` ;
   - Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul) dans chaque dépôt enfant, rejeu d'un fichier par appel pour chaque test cité dans ISC-51, ISC-52, ISC-53 + grep des logs release + `flutter test test/goldens` dans Rider et Driver (jamais `--update-goldens`). INTERDIT : `flutter build`/`run`, gradle. Les captures appareil ne sont pas rejouables sans émulateur : dis-le dans INTERPRÉTÉ sans fabriquer de verdict. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets les arbres propres (`git status --porcelain` vide dans chaque dépôt ; `pubspec.lock` restauré).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
