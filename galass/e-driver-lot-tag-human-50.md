# E (Driver) — Driver lot : poser le tag `[scope:human]` sur ISC-50 (ISATool replace)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`** (tip ≥ `2848d6c`).
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Scope strict
UNE seule modification : sur la ligne `- [ ] ISC-50: …`, ajouter à la fin le tag, comme sur l'ISA du Rider :
`ISATool replace --old "[app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: lecture code + test]" --new "[app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: lecture code + test] [scope:human — captures avant absentes, écran identifié sur capture actuelle]"`
(la chaîne `--old` est unique dans le fichier ; vérifier avant : 1 occurrence.) **Ne PAS cocher ISC-50** (c'est Papa qui signe avec `human-tick`). Aucune autre ligne.

## Ordre
1. `grep -c` de la chaîne `--old` = 1, sinon STOP.
2. **ISATool `verify`** ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. ISATool `replace` ci-dessus.
4. Vérifier : `git diff` = la seule ligne ISC-50 (+ frontmatter updated/isa_stamp) ; ISC-50 toujours `[ ]` ; `progress:` inchangé.
5. Commit `chore(isa): E tag scope:human sur ISC-50 — driver lot`. **git push**. **STOP**.

## Anti
Pas de secret. Pas de tick. Pas main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : SHA HEAD, verify OK, diff de la ligne ISC-50.
