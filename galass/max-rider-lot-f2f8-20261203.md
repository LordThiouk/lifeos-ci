# Max (step 7, LECTURE SEULE) — Rider lot client, groupe F2+F8

Dépôt `Galass_Rider`, branche `integration/rider-ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.

Rôle : GO/NO-GO de Max pour le groupe **F2+F8** uniquement. Tu ne modifies RIEN : ni code, ni ISA, ni commit, ni push, ni tick, aucun `ISATool` en écriture, aucun `.fullrun`. Tu n'écris que `/tmp/task_done.md`. Ne touche jamais `MEMORY/WORK/20261006-galass-rider-multistop/`.

Contexte : les 3 verify (code-review, Forge audit, Silas) de F2+F8 sont PASS avec rejeu réel (no_cache) au `files_hash` `4279bba4f6c5b4768519e37ffa6a5cbb480dd0f0afe89b1a7ce722fd7a83bea5` ; la signature de la porte verify (fr-sign-verify, run 47079058547) a ajouté ensuite un commit qui ne touche que le carry (`fullrun-carry.json`) : `a31c7445..096b44a2`. Tout autre changement dans le périmètre de F2+F8 après `a31c7445` est BLOCK.

À faire :
1. `git rev-parse HEAD` ; `git diff --stat a31c7445..HEAD` : seul le carry (ou l'ISA) peut avoir changé. Calcule `bash /opt/lifeos-ci-tools/opencode/isa-features.sh hash MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md --feature F2+F8 --repo .` : doit valoir `4279bba4…bea5` ; sinon BLOCK. Extrais le groupe : `bash /opt/lifeos-ci-tools/opencode/isa-features.sh extract MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md --feature F2+F8`. Toutes les ISC de F2 et de F8 doivent être cochées avec une preuve ; les ISC retirées (ISC-22, ISC-22.1, ISC-30, ISC-30.1, Bridge-3) ne sont pas jugées ; ISC-50 est humaine (`[scope:human]`), ne la touche pas.
2. Rejoue les tests nommés dans les preuves de F2 et de F8 DANS CE JOB et colle la sortie brute : Flutter 3.44.8 installé HORS dépôt (`git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`, seul), `flutter pub get` (seul), un fichier de test par appel (`git ls-files | grep <nom>` pour le chemin), chaque commande ≤ 90 s. INTERDIT : `flutter build`/`run`, gradle, `--update-goldens` (goldens rejoués tels quels). Les preuves sur appareil/émulateur ne sont pas rejouables : dis-le, sans fabriquer de verdict. Si un chiffre cité ne se reproduit pas exactement, ou si rien n'est rejoué : BLOCK.
3. Aucun secret dans les fichiers lus ; ne lis pas `evidence/`, `kuna_*.c`, `match_*.md` ; jamais de `HF_TOKEN`. Remets l'arbre propre (`git status --porcelain` vide ; `pubspec.lock` restauré).

Sortie : `/tmp/task_done.md` dont la 1re ligne est EXACTEMENT `{"status":"pass"}` ou `{"status":"fail"}` (JSON strict), puis : SHA audités, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict`, sorties brutes des tests, PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première. En cas de doute : fail.
