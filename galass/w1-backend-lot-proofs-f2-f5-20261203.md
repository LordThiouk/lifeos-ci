# Mise à jour ciblée de 4 lignes de preuve — Backend lot client (2026-12-03)

Dépôt `Galass_backend`, branche `integration/ms-lot-20261129`. ISA unique : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants en lecture : `../extra/Galass_Rider`, `../extra/Galass_Driver`.

## Contexte
Les verify F2 et F5 ont rejoué les tests et les ont trouvés verts, mais 4 chiffres cités dans `## Verification` sont périmés par rapport à la sortie réelle au tip actuel :
- ISC-21.3 : `camera_denied_test` cité 5/5 (Driver).
- ISC-21.4 : `capture_size_test` cité 5/5 (Driver) ; la partie backend (PHPUnit upload) ne change pas.
- ISC-22.1 : `driver_kyc_pending_refresh_test` cité 7/7 (Driver).
- ISC-51 : `otp_phone_display_test` cité 3/3 (Rider).

## Périmètre (seulement ces 4 ISC)
Corriger, pour ISC-21.3, ISC-21.4, ISC-22.1 et ISC-51, la ligne de preuve de `## Verification` avec le chiffre RÉELLEMENT mesuré dans ce job et le sha7 du dépôt où la commande a tourné, nommé (`Driver@<sha7>`, `Rider@<sha7>`). Le texte et le périmètre des ISC (lignes `- [x] ISC-…` des Claims) restent strictement inchangés. Aucune autre ISC n'est touchée.

## Interdits (absolus)
- L'ISA n'est modifiée QUE via `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts <verbe> …` (une commande par appel, sans `;` `&` `|`). Aucune édition manuelle, aucun autre fichier, aucun code, aucun autre dossier ISA.
- Aucune case décochée, aucune ISC retirée ni renommée, aucune ISC cochée en plus. ISC-30, ISC-30.1, Bridge-3 et ISC-50 : ne pas y toucher.
- Pas de `flutter build`/`run`, pas de gradle ; `--update-goldens` interdit ; goldens non requis ici.
- Pas de checkout de `main`, pas de merge, pas de force-push, pas de `git reset`/`revert`. Aucun push (le workflow pousse). Ne jamais lire `evidence/`, `kuna_*.c`, `match_*.md`. Jamais de `HF_TOKEN`. Aucun secret ni IP.
- Une commande bash ≤ 90 s (coupe-circuit silence 180 s) : découpe en appels courts (clone seul, `pub get` seul, un fichier de test par appel). Timeout ou quota : arrêt propre, rapport sur ce qui est fait.

## Déroulé
1. `git rev-parse HEAD`, `git status --porcelain` (vide). Lis l'ISA. Repère les lignes `## Verification` actuelles des 4 ISC (toutes les lignes qui commencent par `- ISC-21.3:`, `- ISC-21.4:`, `- ISC-22.1:`, `- ISC-51:`).
2. Flutter 3.44.8 HORS dépôt : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` (seul), puis `export PATH=/tmp/fm/flutter/bin:$PATH`.
3. Driver : `git -C ../extra/Galass_Driver fetch origin` puis `git -C ../extra/Galass_Driver checkout --detach origin/integration/driver-ms-lot-20261129` ; `flutter pub get` dans `../extra/Galass_Driver` (seul). Rejoue, un fichier par appel : `flutter test test/core/camera/camera_denied_test.dart`, `flutter test test/core/camera/capture_size_test.dart`, `flutter test test/presentation/kyc/driver_kyc_pending_refresh_test.dart`. Relève le N exact (`+N: All tests passed!`) et le sha7 Driver. Rider : même méthode avec `origin/integration/rider-ms-lot-20261129`, `flutter test test/presentation/auth/otp_phone_display_test.dart`. Backend (ISC-21.4, partie PHP, pour confirmer qu'elle reste exacte) : `cd core && php artisan test --filter='DriverVerificationCameraUploadTest|DriverRegisterPhotoTest|DriverRegisterPhotoUploadLimitTest'`. Remets chaque dépôt propre (`git checkout -- pubspec.lock`, `git status --porcelain` vide).
4. Pour chaque ISC dont le chiffre rejoué diffère du chiffre cité : corrige la ligne de preuve existante avec `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts replace <ISA> --old "<fragment exact et unique de la ligne ## Verification>" --new "<même fragment avec le chiffre mesuré et @Repo@sha7>"`. Le fragment `--old` doit venir de la section `## Verification` et être unique dans le fichier ; si `replace` refuse (non unique), élargis le fragment à la ligne de preuve entière. Si la ligne de preuve d'une ISC est introuvable, ne fabrique rien : rapporte-le. Si un chiffre rejoué est identique au chiffre cité, ne modifie rien pour cette ISC. Ne remplace JAMAIS un fragment appartenant à une ligne `- [x] ISC-…` des Claims.
5. `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify <ISA>` : le nombre de cases cochées doit rester identique à celui du départ.
6. Commit du SEUL `ISA.md` (message `chore(isa): preuves F2/F5 alignées sur le rejeu au tip`), SANS push. Aucun autre commit.
7. `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --next code-reviewer --details` : rapporte la sortie exacte (périmées / sans `[@sha]`), sans contournement.

## ISC-22 (preuve appareil) — ne rien cocher, ne rien inventer
Ne modifie ni ne ticke ISC-22. Indique seulement : (a) son état actuel dans l'ISA (case cochée ou ouverte, texte de sa preuve), (b) si la ligne de preuve cite un fichier de capture émulateur réel qui existe dans le dépôt (vérifie par `git ls-files <chemin>` en dehors de `evidence/`) ou seulement un run Artemis / un verdict en `## Decisions`, (c) s'il n'existe aucune vraie capture : écris explicitement « ISC-22 : aucune capture émulateur réelle trouvée, preuve device ouverte / non vérifiée » dans le rapport.

## Rapport `/tmp/task_done.md`
- 1re ligne : `{"status":"pass"}` si les 4 lignes sont alignées (ou déjà exactes) et `verify` est vert, sinon `{"status":"fail"}`.
- Tableau `ISC | commande rejouée | chiffre cité avant | chiffre observé | sha7 | modifiée (oui/non)`, avec la sortie brute de chaque test.
- Sections PROUVÉ (mesuré ici) vs INTERPRÉTÉ ; section ISC-22 comme ci-dessus ; SHA de départ et du commit ; sortie du préflight final.
- Dernière ligne : `VERDICT: PASS` ou `VERDICT: FAIL`, cohérente avec la première.
