# Antenly human-tick démo — build F2 (lot C)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.
Feature : **F2** seulement.

Ton rôle : **Engineer/Forge**, phase build. Écriture ISA **uniquement via ISATool.ts**.

## Faire
- Preuve ISC-HT-2 : `bash -c 'echo OK'` (sortie OK).
- Coche **seulement ISC-HT-2** après preuve réelle (`ISATool tick --evidence`).
- Ne coche pas ISC-HT-1, ISC-HT-3, ISC-HT-4.
- Ne lance pas verify ni human-tick.

## Interdits
Pas de merge, push main, force-push, model=, secrets, isa-human-tick.yml.
Ne touche aucune vraie ISA (#40/#41/#50/#52/#53).
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} ; ISC-HT-2 coché ou non ; human restent `[ ]`.
