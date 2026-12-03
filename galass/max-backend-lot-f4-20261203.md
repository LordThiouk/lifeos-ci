# Max (step 7, LECTURE SEULE) — Backend lot client, feature F4

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

Rôle : GO/NO-GO de Max pour la feature **F4** uniquement (ISC-40 à ISC-44). Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F4 sont PASS avec rejeu réel (`no_cache=true`) au SHA `e13b5a2` du backend (Rider `2922778`, Driver `e401734`). La signature `fr-sign-verify` n'ajoute ensuite que des commits touchant `MEMORY/WORK/2026-11-22-galass-lot-client/fullrun-carry.json` (et/ou l'ISA).

À faire :
1. `git rev-parse HEAD` ; `git diff --stat e13b5a2..HEAD` : seul le carry (`fullrun-carry.json`, ou l'ISA) peut avoir changé ; tout autre changement dans le périmètre de F4 est BLOCK. Lis l'ISA, extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --feature F4`. Toutes les ISC de F4 doivent être cochées avec une preuve ; les ISC retirées (ISC-30, ISC-30.1, Bridge-3, ISC-10.x, ISC-11.x) ne sont pas jugées ; ISC-50 est humaine (`[scope:human]`), ne la touche pas.
2. Rejoue les tests de F4 dans CE job et colle la sortie brute : PHP (`cd core && php artisan test --filter=...`, un filtre par appel, ≤ 90 s, pour tous les tests cités dans ISC-40..44 : `ServiceOrderVisibilityTest`, `RiderServiceListOrderTest`, `HiddenServiceRideTest`, etc.). INTERDIT : `flutter build`/`run`, gradle, `--update-goldens`. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets les arbres propres (`git status --porcelain` vide dans chaque dépôt).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
