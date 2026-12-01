# G3b (backend MS) — fermer des notes historiques sur décision Papa (ISATool/bun)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `ec0292fcf`). ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`.
Décision Papa 01/12 00:35 (relais Nix) : fermer les notes déjà dépassées, hors scope V2 ou remplacées par décision (runbooks et plateau E2E remplacés par tests — décision Papa 30/11 11:41). Ne PAS fermer la note ISC-39 / ISC-39.1 / ISC-39.2 (sondes staging) ni aucun ISC.

## Notes à fermer (début exact de la ligne `- [ ] …`) et raison
- `**F9 deferrals (2026-10-27, hors diff F9)**` : hors scope V2.
- `**R8-9 device proof**` : assoupli par tests automatiques verts (règle Papa 30/11 11:07).
- `**F13-3 close runbook (prochaine session, 2026-11-16)**` : remplacé par tests (Papa 30/11 11:41).
- `**F13-3 close runbook v2 (prochaine session, 2026-11-16 23:55)**` : idem.
- `**E2E multistop — plateau mesuré 14/30 P0` : plateau historique remplacé par tests (Papa 30/11 11:41).

## Scope strict
Uniquement ces lignes. Aucun `ISC-`, aucun `Bridge-`, aucune autre note, pas de changement de `phase`.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor ec0292fcf HEAD`. Sinon STOP. `bun <ISATool.ts> verify <ISA>` (mismatch → **un seul** `adopt`, re-verify). Avant : md5 des IDs, `[x]`/`[ ]`, `progress`.
2. Pour chaque note : retrouver la ligne (`grep -n`), `replace --old "- [ ] <début exact unique>" --new "- [x] <début exact unique>"`, puis `append --section "Decisions" --text "2026-12-01 — Papa : note <nom> fermée : <raison>"`. Si le début n'est pas unique ou la ligne introuvable : NE PAS fermer, le dire. Ne rien supprimer.
3. Contrôle : IDs identiques ; `progress` inchangé (les notes ne comptent pas) ; `verify` OK ; exactement N lignes `[ ]`→`[x]` (N = notes fermées). Sinon STOP, ne pas pousser.
4. Commit `chore(isa): fermer notes historiques — backend MS (g3b-backend-ms-notes-b)`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Aucun secret/IP/token. Aucun code modifié. Timeout/quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
1re ligne `{"status":"pass"}` (toutes fermées) ou `{"status":"fail"}`. Puis liste fermée / non fermée + comptes avant/après. PROUVÉ vs INTERPRÉTÉ.
