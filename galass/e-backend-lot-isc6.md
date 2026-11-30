# E (backend) — backend lot : reformuler puis cocher ISC-6 (ISATool)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `e3c999b3f`).
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Décision Papa 30/11 (20:43 puis 20:56) : ISC-6 reformulée « oui »
Ancienne claim : `- [ ] ISC-6: Anti: aucune PR du lot n'est fusionnée, aucun push sur `main`, aucun force-push. [app: backend+Rider+Driver · classe: correctif dû · preuve: gh api : PR en brouillon, mergedAt nul]`
Nouvelle claim (même ID, même case) : « Anti: aucune PR de code du lot n'est fusionnée sur `main`, aucun push direct et aucun force-push sur `main` (PR docs #9 du plan exclue ; elle est antérieure au code). Les merges vers les branches d'intégration sont autorisés. »

## Scope strict
1. `ISATool replace` : `--old` = la ligne exacte `aucune PR du lot n'est fusionnée, aucun push sur `main`, aucun force-push.` (copier du fichier, vérifier 1 occurrence) ; `--new` = la nouvelle formulation ci-dessus (garder le reste de la ligne : `[app: …]` et la preuve, remplacer la preuve par `preuve: git log origin/main depuis le 22/11 + gh api pulls base=main`).
2. `ISATool tick` ISC-6 — **uniquement** ISC-6. Aucune autre case.

## Preuve à recalculer (mesurée par l'opérateur le 30/11, à refaire si possible)
- Backend `origin/main` depuis le 22/11 : 3 commits seulement : `2aa0dcd1f` PR #9 docs ISA plan (22/11, exclue), `2dd05ac12` PR #11 « multistop e2e » (26/11, branche de travail hors lot), `7c6ee4145` « revert: annuler merge PR #11 » (26/11, commit de revert normal, pas de force-push). Vérifier : `git fetch origin main` puis `git log origin/main --since=2026-11-22 --oneline` et `git log origin/main --merges --since=2026-11-22` ; confirmer qu'aucun commit de `integration/ms-lot-20261129` n'est ancêtre de `origin/main` (`git merge-base --is-ancestor origin/main HEAD` est vrai mais l'inverse est faux).
- Rider et Driver : 0 commit sur `main` depuis le 22/11 (mesuré par l'opérateur).
- Écrire dans l'evidence la mention : « #11 mergée puis revertée le 26/11, hors lot ; #9 plan docs exclue (décision Papa 30/11) ».

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor e3c999b3f HEAD`.
2. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. `replace` puis `tick` ISC-6 (evidence = preuve ci-dessus + SHA HEAD pour `[@sha]`).
4. `ISATool append --section "Decisions" --text "2026-11-30 20:56 — Papa : ISC-6 reformulée (PR de code du lot sur main ; #9 docs exclue ; #11 mergée puis revertée hors lot)."`
5. Vérifier : exactement **1** case `[ ]`→`[x]` (ISC-6) ; `progress:` recalculé.
6. Commit `chore(isa): E ISC-6 reformulée + cochée — backend lot`. **git push**. **STOP**.

## Anti
Pas de secret. Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, sorties git log, verify OK, ID coché, progress avant/après.
