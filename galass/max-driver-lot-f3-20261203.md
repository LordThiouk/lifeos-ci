# Max (step 7, LECTURE SEULE) — Driver lot client, feature F3

Dépôt `Galass_Driver`, branche `integration/driver-ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

Rôle : GO/NO-GO de Max pour la feature **F3** uniquement. Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F3 sont PASS avec rejeu réel ; la signature de la porte verify (fr-sign-verify) a ensuite ajouté des commits qui ne touchent que le carry (`fullrun-carry.json`). Tout autre changement dans le périmètre de F3 depuis le HEAD audité par les verify (`e401734`) est BLOCK.

À faire :
1. `git rev-parse HEAD` ; `git diff --stat e401734..HEAD` : seul le carry (ou l'ISA) peut avoir changé. Extrais la feature : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --feature F3`. Toutes les ISC de F3 doivent être cochées avec une preuve ; les ISC retirées (ISC-22, ISC-22.1, ISC-30, ISC-30.1, Bridge-3) ne sont pas jugées ; ISC-50 est humaine (`[scope:human]`), ne la touche pas.
2. Rejoue les tests nommés dans les preuves de F3 DANS CE JOB et colle la sortie brute : Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul), un fichier de test par appel (`git ls-files | grep <nom>`), chaque commande ≤ 90 s ; les goldens (`flutter test test/goldens`) rejoués tels quels. INTERDIT : `flutter build`/`run`, gradle, `--update-goldens`. Les preuves sur appareil/émulateur ne sont pas rejouables : dis-le, sans fabriquer de verdict. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets l'arbre propre (`git status --porcelain` vide ; `pubspec.lock` restauré).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
