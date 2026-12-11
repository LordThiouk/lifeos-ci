# Antenly human-tick démo — Vera (signature étape 2, lot C)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.

Ton rôle : **Vera seule**, phase plan. Écriture ISA **uniquement via ISATool.ts**.

## Faire
1. Relis l'ISA démo. Sections substance + anti-claim déjà présentes (fill préalable). N'invente pas de produit.
2. Si un trou mineur ISAGate hard bloque, corrige-le via ISATool (texte démo minimal).
3. Ne coche **aucune** ISC-HT-* (human et non-human restent `[ ]`).
4. Quand `bun ~/.claude/LIFEOS/TOOLS/ISAGate.ts <ISA> --json` donne `blocks: false`, avance FullRun étape 2 :
   `bun ~/.claude/LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 2 --result pass`
   puis committe `fullrun-carry.json` (auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>). Pas de git push (le harnais pousse).
5. Ne lance pas Serena, build, verify, human-tick.

## Interdits
Merge, push main, force-push, model=, secrets, isa-human-tick.yml, vraies ISA (#40/#41/#50/#52/#53).

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} ; SHA ; étape 2 ; toutes ISC-HT encore `[ ]`.
