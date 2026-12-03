# Correction ciblée docs/BUGS.md (l.131, 136, 137) + ré-ancrage preuves ISC-12, 30.2, 40..44, 80..84 — Backend lot client (2026-12-03)

Dépôt cible : `Galass_backend`, branche `integration/ms-lot-20261129`.
ISA unique : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.
Dépôts enfants en lecture seule : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

## Autorisation explicite et séquence obligatoire (garde-fou build)
Ce run est EXPLICITEMENT autorisé à modifier **uniquement les lignes 131 (D-9), 136 (R-6) et 137 (R-7) de `docs/BUGS.md`**, puis à ré-ancrer les preuves dans `ISA.md`.

Pour que le garde-fou du build (`FullRunBuildGuard`) ne juge pas les preuves périmées avant la signature du carry (étape 4), tu DOIS respecter strictement cet ordre de commits :
1. **Commit 1 (`docs/BUGS.md` seul)** : après avoir rejoué les tests Flutter Driver/Rider et vérifié les chiffres et SHA réels, édite uniquement les lignes 131, 136 et 137 de `docs/BUGS.md`, vérifie `git diff docs/BUGS.md` (3 lignes maximum, aucune autre ligne modifiée), puis `git add docs/BUGS.md` et `git commit -m "docs(bugs): aligne chiffres et SHA D-9/R-6/R-7 sur rejeu"` (SANS push). Note `H1=$(git rev-parse --short=7 HEAD)`. `git status --porcelain` doit être vide.
2. **Rejeu & ré-ancrage `ISA.md` AU NOUVEAU TIP `H1`** : seulement APRÈS le Commit 1 (`H1`), rejoue les tests backend (`ISC-12, 30.2, 40, 41, 42, 43, 44`) et rejoue/relève les tests Flutter (`ISC-80, 80.1, 81, 81.1, 82, 82.1, 83, 83.1, 83.2, 84, 84.1`), puis ré-ancre chacune de ces 18 ISC via `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick` (qui apposera `[@<H1>]`).
3. **Commit 2 (`ISA.md` seul)** : commit uniquement `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (`git commit -m "chore(isa): ré-ancrage preuves ISC-12/30.2/40-44/80-84 au tip $H1"`), SANS push.
4. Vérifie `git diff --name-only "$H1..HEAD"` : ce diff ne doit contenir QUE `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Ainsi, aucune modification de `docs/BUGS.md` n'existe après `H1`, et `FullRunBuildGuard` passe à 100 %.

## Interdits (absolus)
- Aucune autre modification de fichier suivi que `docs/BUGS.md` (lignes 131, 136, 137 uniquement) et `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (via `ISATool.ts` uniquement). Aucun code PHP/Dart modifié.
- L'ISA n'est modifiée QUE via `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts <verbe> …` (une commande par appel, sans `;` `&` `|`). Aucune édition manuelle de l'ISA.
- **Ne coche rien de nouveau** : toutes les ISC ciblées sont déjà `[x]` ; vérifie que le compteur `progress` et le nombre de `[x]` restent strictement identiques du début à la fin. Aucune case décochée, aucune ISC retirée ou renommée.
- Ne touche PAS à : `ISC-30`, `ISC-30.1`, `Bridge-3`, `ISC-50`, `ISC-22`, `ISC-85`, ni au dossier `MEMORY/WORK/20261006-galass-rider-multistop/`.
- `ISC-22` et `ISC-80` à `ISC-84` côté appareil (adb/émulateur/logcat/captures) restent NON JUGÉES sans capture émulateur : n'invente rien, ne fabrique aucun verdict device.
- Pas de `flutter build`/`run`, pas de gradle, JAMAIS `--update-goldens`, pas de merge, pas de push sur `main` ni de push manuel (le workflow pousse).
- Ne jamais lire `evidence/`, `kuna_*.c`, `match_*.md`. Jamais de `HF_TOKEN`, aucun secret ni IP dans le rapport.
- Une commande bash ≤ 90 s (coupe-circuit silence 180 s) : appels courts (clone seul, `pub get` seul, un test par appel).

## Déroulé détaillé
1. **État initial** :
   - `git rev-parse HEAD` et `git status --porcelain` (doit être vide). Note le nombre initial de cases `[x]` dans `ISA.md`.
   - Lis les lignes 129-140 de `docs/BUGS.md` et la section `## Verification` de `ISA.md`.
2. **Flutter 3.44.8 HORS dépôt + tests Driver/Rider** :
   - Installe Flutter 3.44.8 hors dépôt si absent : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` (seul), puis utilise `/tmp/fm/flutter/bin/flutter`.
   - Dans `../extra/Galass_Driver` : `git -C ../extra/Galass_Driver checkout --detach origin/integration/driver-ms-lot-20261129` (les refs `origin/...` sont déjà clonées ; ne bloque pas si `git fetch` refuse sans identifiants), note `DRV_SHA7=$(git -C ../extra/Galass_Driver rev-parse --short=7 HEAD)`. Lance `flutter pub get` (seul). Rejoue un fichier par appel et relève les sorties brutes exactes (`+N: All tests passed!`) :
     - `test/data/services/foreground_location_boot_test.dart`
     - le test `gradle_jvmargs_test.dart` (trouve son chemin exact via `git -C ../extra/Galass_Driver ls-files '*gradle_jvmargs*'`)
     - `test/presentation/dispatch/offer_countdown_test.dart`
     - `test/presentation/dispatch/single_offer_surface_test.dart`
     Remets `../extra/Galass_Driver` propre (`git -C ../extra/Galass_Driver checkout -- pubspec.lock` si modifié ; `status --porcelain` vide).
   - Dans `../extra/Galass_Rider` : `git -C ../extra/Galass_Rider checkout --detach origin/integration/rider-ms-lot-20261129`, note `RDR_SHA7=$(git -C ../extra/Galass_Rider rev-parse --short=7 HEAD)`. Lance `flutter pub get` (seul). Rejoue un fichier par appel et relève les sorties brutes exactes :
     - `test/data/controller/ride/ride_map_roundtrip_test.dart`
     - `test/data/controller/select_location_dispose_test.dart`
     - les tests `no_driver` (vérifie le(s) chemin(s) exact(s) via `git -C ../extra/Galass_Rider ls-files '*no_driver*'`)
     - `test/presentation/ride/payment_state_latency_test.dart`
     - `test/data/controller/payment_update_test.dart`
     Vérifie aussi `git -C ../extra/Galass_Rider cat-file -e 1749d24^{commit}` si tu cites `@1749d24`. Remets `../extra/Galass_Rider` propre (`status --porcelain` vide).
3. **Correction `docs/BUGS.md` (lignes 131, 136, 137) + Commit 1** :
   - Sur `docs/BUGS.md` uniquement, corrige les 3 lignes avec les chiffres réellement rejoués et des SHA valides vérifiés (`cat-file -e` dans le dépôt nommé) :
     - **Ligne 131 (D-9)** : remplace `12/12 au SHA \`97c1e1b\`` par le chiffre réel rejoué (`14/14`) au SHA vérifié (`Driver@97c1e1b` / `Driver@$DRV_SHA7` selon ce qui est rejoué — préfère `Driver@$DRV_SHA7`).
     - **Ligne 136 (R-6)** : précise les chiffres réellement rejoués pour chaque fichier (`select_location_dispose_test.dart` `2/2` + `payment_update_test.dart` `6/6` = `8/8`) avec le SHA Rider vérifié (`Rider@$RDR_SHA7`, et/ou `Rider@1749d24` vérifié par `cat-file -e`).
     - **Ligne 137 (R-7)** : remplace `5/5 (\`@1749d24\`)` par `6/6` réellement rejoué (`Rider@1749d24` / `Rider@$RDR_SHA7`), et remplace le SHA `97c1e1b` (commit Driver inexistant dans Rider !) par le bon SHA vérifié (`Rider@$RDR_SHA7` ; et si tu cites aussi le backend, `Backend@<base_sha7>`). Vérifie avec `git -C ../extra/Galass_Rider cat-file -e` que tout SHA Rider cité existe dans `Galass_Rider`.
   - Vérifie `git diff docs/BUGS.md` (seules les lignes 131, 136, 137 modifiées).
   - Commit `docs/BUGS.md` seul (`git add docs/BUGS.md` puis `git commit -m "docs(bugs): aligne chiffres et SHA D-9/R-6/R-7 sur rejeu"`). Note `H1=$(git rev-parse --short=7 HEAD)`.
4. **Rejeu tests backend (APRÈS Commit 1 `H1`)** :
   - Dans `core/` (`cd core && php artisan test --filter=...`, un filtre par appel) :
     - `AdminVehicleRedirectTest` (ISC-12)
     - `Payment` (ISC-30.2)
     - `ServiceOrderVisibilityTest` (ISC-40, ISC-41)
     - `RiderServiceListOrderTest` (ISC-42)
     - `HiddenServiceRideTest` (ISC-43, ISC-44)
   - Assure-toi qu'aucun fichier parasite n'est laissé (`git status --porcelain` vide).
5. **Ré-ancrage via `ISATool.ts tick` (au tip `H1`)** :
   - Pour chaque ISC ci-dessous (18 au total), exécute `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --isc <ISC> --evidence "<preuve>"` (chaque preuve ≥ 20 car., avec commande exacte, chiffre réellement observé, et `Driver@$DRV_SHA7` ou `Rider@$RDR_SHA7` pour ISC-80..84.1 ; pour ISC-41, conserve aussi la mention de la capture existante `MEMORY/WORK/2026-11-22-galass-lot-client/_ephemeral/ISC-41-admin-services-20261202.png` ; pour ISC-80..84, précise que la partie appareil reste non jugée sans capture émulateur) :
     - `ISC-12`, `ISC-30.2`, `ISC-40`, `ISC-41`, `ISC-42`, `ISC-43`, `ISC-44`
     - `ISC-80`, `ISC-80.1`, `ISC-81`, `ISC-81.1`, `ISC-82`, `ISC-82.1`, `ISC-83`, `ISC-83.1`, `ISC-83.2`, `ISC-84`, `ISC-84.1`
   - Pour `ISC-83.2`, ne cite que le(s) chemin(s) de test qui existent réellement dans `../extra/Galass_Rider` et le total exact observé.
6. **Contrôles & Commit 2 (`ISA.md` seul)** :
   - `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`
   - Vérifie que le nombre de `[x]` dans `ISA.md` est STRICTEMENT égal à celui du départ.
   - Commit uniquement `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (`git add MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` puis `git commit -m "chore(isa): ré-ancrage preuves ISC-12/30.2/40-44/80-84 au tip $H1"`), SANS push.
   - Vérifie `git status --porcelain` vide et `git diff --name-only "$H1..HEAD"` = uniquement `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.
   - Lance `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --start-step verify --chain-phase verify --next code-reviewer --details` et vérifie `FullRunBuildGuard` (`buildGuard` doit retourner `ok: true`, 0 stale, 0 unanchored).

## Rapport `/tmp/task_done.md`
- 1re ligne : `{"status":"pass"}` si `docs/BUGS.md` l.131/136/137 corrigées et commitées avant `ISA.md`, toutes les 18 ISC ré-ancrées au tip `H1` avec chiffres rejoués, `ISATool.ts verify` vert et `buildGuard` `ok: true` ; sinon `{"status":"fail"}`.
- Tableau des 3 lignes `docs/BUGS.md` modifiées (avant / après / SHA vérifié) et tableau des 18 ISC ré-ancrées (ISC | commande | sortie brute observée | sha | ancrage `[@H1]`).
- Sorties brutes complètes (résumés PHPUnit et `All tests passed!` Flutter).
- Mention explicite : `ISC-22` et `ISC-80 à 84` côté appareil non jugées sans capture émulateur ; aucune nouvelle case cochée ; SHA initial, `H1` (`docs/BUGS.md`), `H2` (`ISA.md`), sortie du préflight et de `buildGuard`.
- Dernière ligne : `VERDICT: PASS` ou `VERDICT: FAIL`, cohérente avec la première.
