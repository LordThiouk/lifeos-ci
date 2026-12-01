# G5 (Rider lot) — fermer Bridge-1 (ISATool/bun)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**. ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` (seule case ouverte : `Bridge-1`).
Décision Papa 01/12 00:35 + assouplissement 30/11 11:07 : test automatique vert au SHA d'intégration remplace capture e2e.

## Scope strict
Cocher **uniquement** `Bridge-1`. Pas de `phase`.

## Ordre
1. `git rev-parse HEAD` ; `bun <ISATool.ts> verify <ISA>` (mismatch → un seul `adopt`). Avant : md5 des IDs, `[x]`/`[ ]`, `progress`.
2. Preuve backend déjà mesurée (run lifeos-ci 46546640026, backend `68325c51d`) : `ServiceOrderVisibilityTest` + `RiderServiceListOrderTest` verts (ordre/visibilité admin = API Rider).
3. Côté Rider : trouver (`grep -rn`) le test qui prouve que la liste des services affichée respecte l'ordre de la réponse API ; le rejouer (Flutter 3.44.8 hors dépôt : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter`), recopier le résumé. Aucun test Rider trouvé ou rouge → NE PAS cocher, le dire.
4. Si prouvé : `tick --isc Bridge-1 --evidence "backend 68325c51d tests verts (run 46546640026) + Rider <fichier test> vert au SHA <HEAD> : <résumé>"`.
5. Contrôle : IDs identiques ; une seule case `[ ]`→`[x]` ; `verify` OK ; Rider lot à 0 case ouverte. Sinon STOP, ne pas pousser.
6. Commit `chore(isa): fermer Bridge-1 — rider lot`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Pas de `flutter build`/`run`, pas de `--update-goldens`. Aucun secret/IP. Timeout/quota → STOP.

## Rapport
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}` ; preuve ; PROUVÉ vs INTERPRÉTÉ.
