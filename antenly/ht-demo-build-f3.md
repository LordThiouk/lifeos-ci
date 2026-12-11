# Antenly human-tick démo — build F3 (lot C)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.
Feature : **F3** seulement.

Ton rôle : **Engineer/Forge**, phase build. Écriture ISA **uniquement via ISATool.ts**.

## Faire
- Preuve ISC-HT-4 : `test -f MEMORY/WORK/2026-12-10-human-tick-demo/README.md` (ou créer README minimal démo si absent, puis retester).
- Coche **seulement ISC-HT-4** après preuve (`ISATool tick --evidence`).
- Ne coche **pas** ISC-HT-3 ([scope:human] doit rester `[ ]`).
- Ne coche pas ISC-HT-1 ni ISC-HT-2.
- Ne lance pas verify ni human-tick.

## Interdits
Pas de merge, push main, force-push, model=, secrets, isa-human-tick.yml.
Ne touche aucune vraie ISA.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} ; ISC-HT-4 ; ISC-HT-3 reste `[ ]`.
