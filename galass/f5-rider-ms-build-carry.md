# F5 (Rider MS) — étape Build : constat 0 claim à construire + carry signé (Papa 01/12 01:21)

Dépôt `Galass_Rider`, branche `integration/rider-ms-lot-20261129`. ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` (phase climbing, 48/48, 74 `[x]`, 0 `[ ]`). Vera et Serena sont passés ; la porte demande maintenant la preuve Build (`start_step=build`).
But : rejouer la preuve de build au tip pour obtenir le carry signé, SANS toucher aux cases.

## Interdit
Aucun changement de `lib/`, `test/`, goldens, aucune case cochée/décochée, pas de `phase`, pas de `--update-goldens`, pas de `flutter build`/`run`/gradle. Pas de push (la porte pousse). Ni `main`, merge, force-push. Aucun secret/IP. Timeout/quota → STOP.

## Étapes
1. `git rev-parse HEAD` ; `bun <ISATool.ts> verify <ISA>` (mismatch → un seul `adopt`, re-verify).
2. Installer Flutter hors dépôt si absent : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter && export PATH=/tmp/fm/flutter/bin:$PATH && flutter pub get` ; restaurer `pubspec.lock` si modifié (`git checkout -- pubspec.lock`).
3. Rejouer : `flutter test` (suite complète), `flutter test test/goldens` (comparaison seule), `flutter analyze`. Recopier les lignes de résumé exactes. Un rouge → verdict `fail`, aucune écriture.
4. Constat : `grep -c '^\s*- \[ \]'` = 0 ; 0 claim à construire.
5. Si tout vert : exporter le carry signé de l'étape build (préambule CI), commit `wip(carry)`. Sinon STOP.
6. Rapport `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}` ; résumés flutter exacts ; PROUVÉ vs INTERPRÉTÉ.
