# Max (step 7, LECTURE SEULE) — Backend lot client, feature F7

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

Rôle : GO/NO-GO de Max pour la feature **F7** uniquement (ISC-80 à ISC-84.1). Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F7 sont PASS avec rejeu réel (`no_cache=true`) au SHA `e13b5a2` du backend (inclut `a6e59a2` sur `docs/BUGS.md` l.131/136/137 et `6c6e3bf` sur `ISA.md` ; Rider `2922778`, Driver `e401734`). La signature `fr-sign-verify` n'ajoute ensuite que des commits touchant `MEMORY/WORK/2026-11-22-galass-lot-client/fullrun-carry.json` (et/ou l'ISA).

À faire :
1. `git rev-parse HEAD` ; `git diff --stat e13b5a2..HEAD` : seul le carry (`fullrun-carry.json`, ou l'ISA) peut avoir changé ; tout autre changement dans le périmètre de F7 est BLOCK. Lis l'ISA, extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --feature F7`. Toutes les ISC de F7 doivent être cochées avec une preuve ; les ISC retirées (ISC-30, ISC-30.1, Bridge-3, ISC-10.x, ISC-11.x) ne sont pas jugées ; ISC-50 est humaine (`[scope:human]`), ne la touche pas. Les preuves sur appareil/émulateur (ISC-80 à ISC-84 côté appareil) ne sont pas rejouables sans émulateur : dis-le dans INTERPRÉTÉ sans fabriquer de verdict et sans toucher aux cases.
2. Rejoue les tests de F7 dans CE job et colle la sortie brute :
   - `git -C ../extra/Galass_Rider fetch origin` puis `checkout --detach origin/integration/rider-ms-lot-20261129` ;
   - `git -C ../extra/Galass_Driver fetch origin` puis `checkout --detach origin/integration/driver-ms-lot-20261129` ;
   - Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul) dans Rider et Driver, rejeu d'un fichier par appel pour chaque test Flutter cité dans F7 (Driver : `foreground_location_boot_test.dart`, `offer_countdown_test.dart`, `single_offer_surface_test.dart` ; Rider : `select_location_dispose_test.dart`, `payment_update_test.dart`, etc.) + `flutter test test/goldens` dans Driver et Rider (jamais `--update-goldens`). Vérifie aussi `docs/BUGS.md` l.131, 136, 137. INTERDIT : `flutter build`/`run`, gradle. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets les arbres propres (`git status --porcelain` vide dans chaque dépôt ; `pubspec.lock` restauré).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
