# G4 (Driver lot) — fermer Bridge-2 et la note caméra (ISATool/bun)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**. ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.
Décision Papa 01/12 00:35 + règle d'assouplissement 30/11 11:07 (test automatique vert au SHA d'intégration ou run Artemis 46399940585).

## Scope strict
Fermer **uniquement** : `Bridge-2` et la note `- [ ] **ISC-21…21.4 caméra** …`. PAS `Bridge-4` (flux SMS retiré, décision Papa en attente), PAS `ISC-50`, pas de `phase`.

## Ordre
1. `git rev-parse HEAD` ; `bun <ISATool.ts> verify <ISA>` (mismatch → un seul `adopt`). Avant : md5 des IDs, `[x]`/`[ ]`, `progress`.
2. Bridge-2 : preuve backend déjà mesurée (run lifeos-ci 46546640026, backend `68325c51d`) : `DriverRegisterPhotoTest` + `DriverRegisterPhotoUploadLimitTest` verts (photo stockée dans `driver.image`, fiche admin lit `image_src`). Côté Driver : trouver (`grep -rn`) le test du dépôt qui prouve l'envoi de la photo à l'inscription, le rejouer (Flutter 3.44.8 hors dépôt : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`), recopier la ligne de résumé. Aucun test Driver trouvé ou rouge → NE PAS cocher, le dire.
3. Note caméra : vérifier par `grep -nE "ISC-21(\.[0-4])?:" ISA` que ISC-21, 21.1, 21.2, 21.3, 21.4 sont `[x]` ; rejouer `flutter test test/core/camera` si le dossier existe (résumé exact). Fermer seulement si tout est coché et vert.
4. `tick --isc Bridge-2 --evidence "<commandes → sorties>…"` ; note caméra : `replace` `- [ ] **ISC-21…21.4 caméra**` → `- [x] **ISC-21…21.4 caméra**` puis `append --section Decisions` avec la raison prouvée.
5. Contrôle : IDs identiques ; cases `[ ]`→`[x]` = nombre fermé ; `verify` OK. Sinon STOP, ne pas pousser.
6. Commit `chore(isa): fermer Bridge-2 + note caméra — driver lot`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Pas de `flutter build`/`run`, pas de `--update-goldens`. Aucun secret/IP. Timeout/quota → STOP.

## Rapport
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` (tout fermé) ou `{"status":"fail"}` ; détail par élément ; PROUVÉ vs INTERPRÉTÉ.
