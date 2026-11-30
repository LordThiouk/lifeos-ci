# F (backend MS) — cocher ISC-F4-6 (ISATool, bun)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `2b3b45fa1`). ⚠ La branche `integration/backend-ms-lot-20261129` citée dans certaines notes n'existe pas ; la vraie est celle-ci.
ISA : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`, ligne `- [ ] ISC-F4-6: Bridge-B3 fermé quand ISA enfant rider (preuve e2e/device requise — GO Papa requis, ISA enfant non complete) — `phase: complete`.`

## Décision / preuve (Papa via passation Nix, 30/11 23:05–23:08)
Rider MS est COMPLETE au sens des cases : `Galass_Rider@integration/rider-ms-lot-20261129`, commit `d01c53dea`, `progress: 48/48`, 0 case `[ ]` (mesuré par l'opérateur : 74 `[x]`, 0 `[ ]`). Ticks associés : F4-31 `f89c8e118`, note F4-28 `d01c53dea`. Le GO Papa de la claim = l'instruction de passation. **Réserve à écrire dans l'evidence** : le champ `phase:` du frontmatter de l'ISA Rider MS vaut `learn` (pas `complete`) — ne PAS le modifier (hors scope).

## Scope strict
Cocher **uniquement** ISC-F4-6 (une seule ligne `- [ ] ISC-F4-6:`). Aucune autre case, aucun `replace`, aucune modification de l'ISA Rider.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 2b3b45fa1 HEAD`. Sinon STOP.
2. **ISATool `verify` avec `bun`** (`bun <ISATool.ts> verify <ISA>`). `provenance-mismatch` → **un seul** `adopt`, puis re-verify ; sinon STOP.
3. Noter avant : liste des ID de claims (md5), nombre de `[x]` et `[ ]`, `progress:`.
4. **ISATool tick** `--isc ISC-F4-6` ; evidence : « Rider MS 48/48, 0 case ouverte, Galass_Rider@integration/rider-ms-lot-20261129 d01c53dea (F4-31 f89c8e118, F4-28 d01c53dea) ; GO Papa = passation 30/11 23:05 ; réserve : phase: learn dans l'ISA Rider » + `[@sha HEAD]`.
5. Contrôle après : liste des ID **identique** ; **exactement 1** case `[ ]`→`[x]` ; `progress:` recalculé ; `verify` OK à nouveau. Sinon STOP, ne pas pousser.
6. Commit `chore(isa): F4-6 coché, Rider MS complet — backend MS`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Aucun secret, token ni adresse serveur affiché. Timeout ou quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
SHA HEAD, verify (avant/après), ligne F4-6 avant/après, comptes avant/après, empreinte des ID. **PROUVÉ** vs **INTERPRÉTÉ** séparés.
