# F (Rider MS) — passer `phase: learn` → `phase: climbing` (ISATool, bun)

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (tip ≥ `d01c53dea`). ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

## Décision (Papa 01/12 00:01) : « Met l'ISA en climbing pas learn »
But : que le préflight FullRun ouvre la porte à l'étape verify. Aucune autre modification.

## Scope strict
Changer **uniquement** le champ frontmatter `phase` (`learn` → `climbing`). Aucune case, aucun `replace`, aucun `progress` à la main (ISATool le recalcule).

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor d01c53dea HEAD`. Sinon STOP.
2. `bun <ISATool.ts> verify <ISA>`. `provenance-mismatch` → **un seul** `adopt`, re-verify ; sinon STOP.
3. Avant : `phase:`, `progress:`, md5 de la liste des ID de claims, nombre de `[x]` et `[ ]`.
4. `bun <ISATool.ts> set <ISA> --field phase --value climbing` (vérifier la syntaxe exacte avec `ISATool.ts` sans argument / aide ; ne pas inventer d'option).
5. Après : `phase: climbing` ; liste des ID **identique** ; comptes `[x]`/`[ ]` **identiques** ; `progress:` inchangé ; `verify` OK. Sinon STOP, ne pas pousser.
6. Commit `chore(isa): phase climbing — Rider MS (décision Papa 01/12)`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Pas de `phase: complete`. Aucun secret ni adresse serveur affiché. Timeout/quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
SHA HEAD avant/après, verify avant/après, phase avant/après, comptes, md5 des ID. **PROUVÉ** vs **INTERPRÉTÉ**.
