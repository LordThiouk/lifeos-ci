# Ré-ancrage des preuves + re-signature du build — Driver lot (pour passer verify)

Dépôt `Galass_Driver`, branche `integration/driver-ms-lot-20261129`. ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md` (27/27, phase build). Dossier ISA et carry : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/` — ne lis ni ne modifie aucun autre dossier ISA (multistop).

## Pourquoi
Le préflight verify rend code 2 (porte « build ») : le build a été signé à `928401a2`, puis du code a changé (`ios/Runner/Info.plist` au commit `a71fa1a9`, fichier `_ephemeral/` au commit `b00c0dad`). Les 26 preuves `[@d969a0b]` sont donc périmées pour `buildGuard`. Le changement `Info.plist` est voulu (micro en français) et ne doit pas être modifié.

## Interdit
- Aucun changement de code (`lib/`, `test/`, `ios/`, `android/`, `pubspec*`), aucun nouveau fichier hors `MEMORY/WORK/2026-11-22-galass-driver-lot-client/`. Ne supprime pas `_ephemeral/`.
- Aucune édition manuelle de `ISA.md` : uniquement `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts <verbe> …` (une commande par appel, sans `;` `&` `|`).
- Aucune case cochée sans preuve réellement rejouée dans CE job : si un test échoue ou ne peut pas tourner, ne pas le re-cocher, le lister dans le rapport.
- Ne touche pas à ISC-50 (`[scope:human]`, signature humaine). Pas de merge, pas de force-push, pas de `git reset/revert`. Aucun secret/IP affiché. Timeout/quota → STOP proprement.
- Après la dernière signature : AUCUN commit hors `MEMORY/` (sinon les preuves redeviennent périmées).

## Règle anti-silence (coupe-circuit 180 s)
Une commande bash ne doit JAMAIS dépasser 90 s. Découpe : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` seul ; puis `export PATH=/tmp/fm/flutter/bin:$PATH && flutter pub get` seul ; puis un `flutter test <fichier>` par appel. Après les tests, remets le dépôt propre : `git checkout -- pubspec.lock` si modifié, supprime tout fichier non suivi généré (jamais dans `MEMORY/`). `git status --porcelain` doit être vide avant chaque tick.

## Étapes
1. `git rev-parse HEAD` ; `git status --porcelain` (vide). Lis l'ISA en entier.
2. `bun ~/.claude/LIFEOS/TOOLS/CheckCompleteness.ts <ISA> --json` ; note le résultat.
3. Ligne mal formée : `- - [ ] ISC-10.3: RETIRÉ …` (double tiret, case ouverte). Les retraits frères (ISC-10, 10.1, 10.2) sont écrits `- ISC-10.x: RETIRÉ …` sans case. Corrige UNIQUEMENT cette ligne, avec `ISATool.ts` (regarde `ISATool.ts --help` pour le verbe de remplacement exact), pour qu'elle devienne `- ISC-10.3: RETIRÉ …` (texte inchangé). Puis `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` : doit rester `got build` sans nouvelle redescente (vera/serena/scope). Si la correction provoque une redescente de scope, ANNULE-la par ISATool (même ligne, état d'origine), note-le dans le rapport et continue sans elle.
4. Installe Flutter 3.44.8 hors dépôt (règle anti-silence). `flutter pub get` puis restaure l'arbre propre.
5. Pour CHAQUE critère coché `[x] ISC-…` (ISC-20, 20.1, 21, 21.1, 21.2, 21.3, 21.4, 22, 22.1, 23, 23.1, 52, 53, 60, 61, 66, 67, 68, 69, 70, 80, 80.1, 81, 81.1, 82, 82.1 ; pas ISC-50) : relis sa ligne de preuve dans `## Verification`, rejoue la commande citée (`flutter test <fichier>`, `git grep`, `flutter analyze --no-pub <fichier>`…) SANS modifier de code. Si c'est vert, ré-ancre : `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick <ISA> --isc ISC-x --evidence "<commande> -> <N/N PASS> au HEAD <sha7>"` (≥ 20 caractères, résultat mesuré dans CE job). Regroupe les critères qui partagent le même fichier de test mais fais un tick par critère.
   Cas particuliers (preuve honnête, n'écris que ce qui est mesuré) :
   - **ISC-61** : le test `test/tool/gradle_jvmargs_test.dart` et `-Xmx4G` dans `android/gradle.properties` sont mesurables. La « conclusion du run CI » citée (`lifeos-ci run 45944794540`) est un run de lifeos-ci, pas un build Driver : ne l'invoque PAS comme preuve de build. Écris l'evidence ainsi : « -Xmx4G (gradle.properties) + gradle_jvmargs_test N/N PASS ; build CI Driver non observable dans ce job (étape Papa) ». Signale ISC-61 dans le rapport comme point à trancher par Papa.
   - **ISC-81 / 81.1** : rejoue `offer_countdown_test`. Le backend expose maintenant `offer_timeout` (Galass_backend, commit `1076336e`), mais ce dépôt n'est pas rejouable ici : écris dans l'evidence ce qui est mesuré côté Driver et note « côté backend : commit 1076336e, non rejoué ici ».
   - **ISC-22 / 22.1** : rejoue `driver_kyc_pending_refresh_test` ; ne revendique pas de capture PNG absente du pack.
   - **ISC-70** : en plus du test, `git grep -n NSMicrophoneUsageDescription -A1 ios/Runner/Info.plist` doit montrer le texte français ; cite la ligne.
6. `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify <ISA>` doit être cohérent. `git status --porcelain` : seuls `ISA.md` (et `fullrun-carry.json` après signature) peuvent différer.
7. Signature du build : exporte le carry signé (étapes 1–4) au HEAD courant via le préambule CI, puis commit des seuls `ISA.md` et `fullrun-carry.json` : `chore(isa): ré-ancrage des preuves + carry build signé (verify) — driver lot`.
8. Vérification finale OBLIGATOIRE : `FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --next code-reviewer --details` doit sortir `codes: aucun`, `got verify`, 0 périmée, 0 sans [@sha]. Sinon : rapporte la sortie exacte, sans contournement ni nouveau commit.
9. `/tmp/task_done.md` : première ligne `{"status":"pass"}` seulement si l'étape 8 est verte, sinon `{"status":"fail"}`. Puis : SHA de départ, SHA du commit, liste des critères re-cochés (ID + commande + résultat), critères non re-cochés et pourquoi, sortie de l'étape 8. PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: FAIL` cohérente.
