# Max (step 7, LECTURE SEULE) — Backend lot client, feature F2.1

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

Rôle : GO/NO-GO de Max pour la feature **F2.1** uniquement (ISC-85). Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F2.1 sont PASS avec rejeu réel (`no_cache=true`) au SHA `303a309` (code/ISA identiques à `e13b5a2`, Rider `096b44a`, Driver `e401734`), et le `files_hash` de F2.1 n'a pas changé. Les commits postérieurs à `303a309` ne touchent que `MEMORY/WORK/2026-11-22-galass-lot-client/fullrun-carry.json` (signatures).

À faire :
1. `git rev-parse HEAD` ; `git diff --stat e13b5a2..HEAD` : seuls `MEMORY/WORK/2026-11-22-galass-lot-client/fullrun-carry.json` (et/ou l'ISA) peuvent avoir changé ; tout autre changement dans le périmètre de F2.1 est BLOCK. Lis l'ISA, extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --feature F2.1`. Toutes les ISC de F2.1 doivent être cochées avec une preuve ; les ISC retirées (ISC-30, ISC-30.1, Bridge-3, ISC-10.x, ISC-11.x) ne sont pas jugées ; ISC-50 est humaine (`[scope:human]`), ne la touche pas. Les preuves sur appareil/émulateur (capture caméra sur appareil ISC-85) ne sont pas rejouables sans émulateur : dis-le dans INTERPRÉTÉ sans fabriquer de verdict et sans toucher aux cases.
2. Rejoue les tests de F2.1 dans CE job et colle la sortie brute :
   - `git -C ../extra/Galass_Rider checkout --detach origin/integration/rider-ms-lot-20261129` (si `git fetch origin` échoue faute d'auth, utilise la ref `origin/integration/rider-ms-lot-20261129` déjà clonée) ;
   - Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul) dans `../extra/Galass_Rider`, rejeu d'un fichier par appel : `flutter test test/core/camera/rider_profile_camera_test.dart` + `flutter test test/goldens` (jamais `--update-goldens`). INTERDIT : `flutter build`/`run`, gradle. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets les arbres propres (`git status --porcelain` vide dans chaque dépôt ; `pubspec.lock` restauré).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
