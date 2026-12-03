# Mise à jour ciblée des preuves F7 (ISC-80, 81, 81.1, 84, 84.1) (et propositions pour 3 lignes de docs/BUGS.md) — Backend lot client (2026-12-03)

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`. ISA unique : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

## Contexte
Les verify F7 (code-review, Forge, Silas) ont trouvé les tests verts mais des chiffres et des SHA périmés dans les preuves :
- ISC-80 / ISC-81 / ISC-82 : « tests Driver verts 38/38 » alors que la suite Driver réelle est 652 PASS ; ISC-80.1 : « 15/15 » alors que `foreground_location_boot_test` donne 16 (+1 pour `gradle_jvmargs_test`).
- ISC-81 / ISC-81.1 : `offer_countdown_test` cité 12/12 (ou « suite 581 ») alors que le fichier donne 14 cas au tip Driver.
- ISC-84 / ISC-84.1 : `payment_update_test` cité 5/5 et `dispose` 3/3 ; observé 6 et 2 (somme 8/8 juste, répartition fausse).
- `docs/BUGS.md` l.131 (D-9) : « 12/12 au SHA 97c1e1b » ; l.137 (R-7) : « 5/5 (@1749d24) » et SHA Rider `97c1e1b` qui est un commit Driver ; l.136 (R-6) : SHA à vérifier côté Rider (un SHA `58cc3d8` est un commit backend, pas Rider).
Ces valeurs viennent des verify ; tu les REMESURES ici, tu ne les recopies pas.

## Périmètre
1. `## Verification` de l'ISA : pour ISC-80, ISC-80.1, ISC-81, ISC-81.1, ISC-84, ISC-84.1, corrige la DERNIÈRE ligne de preuve de chaque ISC (la plus basse dans le fichier, du type `- ISC-80: Driver@629ddab: flutter test … -> 16/16 PASS au HEAD …`) avec le chiffre RÉELLEMENT mesuré ici, la commande exacte et le sha7 du dépôt où elle a tourné, nommé (`Driver@<sha7>`, `Rider@<sha7>`). Pour ISC-80 et ISC-81 (preuve Driver : suite), cite la commande rejouée et son compte réel (fichier précis, ou `flutter test` complet si tu l'as rejoué et que ça tient dans les limites de temps) ; ne cite jamais un total que tu n'as pas mesuré. Les lignes anciennes de `## Verification` (historique : rollups, re-ancrages) ne sont PAS modifiées.
2. `docs/BUGS.md` : NE PAS LE MODIFIER dans ce run (le garde du build compte tout fichier hors `MEMORY/` comme du code : un commit sur `docs/BUGS.md` périme les preuves ancrées d'ISC-12, 30.2, 40 à 44 et fait échouer la signature du carry). Tu LIS seulement les lignes 131 (D-9), 136 (R-6), 137 (R-7) et tu rapportes, dans `/tmp/task_done.md`, le texte exact avant/après PROPOSÉ (chiffres et SHA mesurés), sans rien écrire dans le fichier. Chaque SHA proposé doit exister dans le dépôt qu'il nomme (`cat-file -e`).
3. Les lignes `- [x] ISC-…` des Claims restent STRICTEMENT inchangées, y compris leur mention `preuve: … 38/38 …` (la modifier changerait le texte de l'ISC et l'empreinte des critères). Si cette mention reste périmée, rapporte-le dans une section « Écarts restants » ; ne la corrige pas.

## Interdits (absolus)
- L'ISA n'est modifiée QUE via `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts <verbe> …` (une commande par appel, sans `;` `&` `|`). Aucune édition manuelle de l'ISA, aucun autre fichier que l'ISA (pas `docs/BUGS.md`), aucun code, aucun autre dossier ISA.
- Aucune case décochée, aucune ISC retirée ni renommée, aucune ISC cochée en plus. ISC-30, ISC-30.1, Bridge-3 et ISC-50 : ne pas y toucher. ISC-80 à 84 « appareil » (adb reboot, logcat, e2e émulateur) : NON jugées, ne rien inventer, aucun verdict device.
- Pas de `flutter build`/`run`, pas de gradle ; `--update-goldens` interdit ; goldens non requis ici.
- Pas de checkout de `main`, pas de merge, pas de force-push, pas de `git reset`/`revert`. Aucun push (le workflow pousse). Ne jamais lire `evidence/`, `kuna_*.c`, `match_*.md`. Jamais de `HF_TOKEN`. Aucun secret ni IP.
- Une commande bash ≤ 90 s (coupe-circuit silence 180 s) : appels courts (clone seul, `pub get` seul, un fichier de test par appel). Timeout ou quota : arrêt propre, rapport sur ce qui est fait.

## Déroulé
1. `git rev-parse HEAD`, `git status --porcelain` (vide). Lis l'ISA et les lignes 131, 136, 137 de `docs/BUGS.md`. Repère les dernières lignes de preuve `## Verification` des 6 ISC.
2. Flutter 3.44.8 HORS dépôt : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` (seul), puis `export PATH=/tmp/fm/flutter/bin:$PATH`.
3. Driver : `git -C ../extra/Galass_Driver fetch origin` puis `git -C ../extra/Galass_Driver checkout --detach origin/integration/driver-ms-lot-20261129` ; `flutter pub get` dans `../extra/Galass_Driver` (seul) ; note le sha7. Rejoue, un fichier par appel : `flutter test test/data/services/foreground_location_boot_test.dart`, `flutter test test/data/services/gradle_jvmargs_test.dart` (ou le chemin réel de ce test : cherche-le avec `git ls-files | grep gradle_jvmargs`), `flutter test test/presentation/dispatch/offer_countdown_test.dart`. Si le temps le permet, rejoue aussi la suite Driver complète (`flutter test`, par appel ≤ 90 s si possible via les sous-dossiers `test/data`, `test/presentation`, `test/core`, additionne), sinon ne cite aucun total de suite. Rider : même méthode avec `origin/integration/rider-ms-lot-20261129`, `flutter test test/data/controller/payment_update_test.dart`, `flutter test test/data/controller/select_location_dispose_test.dart`, `flutter test test/presentation/ride/payment_state_latency_test.dart`. Relève le N exact (`+N: All tests passed!`) de chaque fichier. Remets chaque dépôt propre (`git checkout -- pubspec.lock`, `git status --porcelain` vide).
4. Pour chaque ISC dont le chiffre ou le SHA rejoué diffère de la dernière ligne de preuve : `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts replace <ISA> --old "<fragment exact et unique de la ligne ## Verification>" --new "<même fragment avec chiffre mesuré et Repo@sha7>"`. Le fragment `--old` vient de `## Verification` et doit être unique dans le fichier (les lignes de preuve de plusieurs ISC se ressemblent : prends la ligne entière avec l'ID et le chemin du test). Si `replace` refuse (non unique), élargis ; si c'est impossible, ne fabrique rien et rapporte. Si le chiffre rejoué est identique au chiffre cité (et le SHA existe), ne modifie rien.
5. Prépare (sans l'écrire) les remplacements proposés pour `docs/BUGS.md` l.131, 136 (SHA seulement) et 137 ; `git status --porcelain` ne doit montrer QUE `ISA.md` (plus aucun autre fichier modifié, ni dans le backend ni dans les dépôts enfants).
6. `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify <ISA>` : le nombre de cases cochées doit rester identique à celui du départ.
7. Commit de `ISA.md` seulement (message `chore(isa): preuves F7 alignées sur le rejeu au tip`), SANS push. Aucun autre commit.
8. `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --next code-reviewer --feature F7 --details` : rapporte la sortie exacte, sans contournement.

## Rapport `/tmp/task_done.md`
- 1re ligne : `{"status":"pass"}` si toutes les lignes concernées sont alignées (ou déjà exactes) et `verify` est vert, sinon `{"status":"fail"}`.
- Tableau `ISC | commande rejouée | chiffre cité avant | chiffre observé | sha7 | modifiée (oui/non)`, avec la sortie brute de chaque test ; tableau BUGS.md PROPOSÉ (ligne, texte avant, texte après, non appliqué).
- Sections PROUVÉ (mesuré ici) vs INTERPRÉTÉ ; « Écarts restants » (mention `38/38` des Claims, parties appareil non jugées) ; SHA de départ et du commit ; sortie du préflight.
- Dernière ligne : `VERDICT: PASS` ou `VERDICT: FAIL`, cohérente avec la première.
