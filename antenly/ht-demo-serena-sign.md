# Antenly human-tick démo — Serena (signature étape 3, lot C)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.

Ton rôle : **Architect/Serena**, phase plan. Écriture ISA **uniquement via ISATool.ts**.

## Faire
1. Relis l'ISA démo (3 features F1–F3). Architecture déjà figée pour la démo — pas de redesign produit.
2. Ne coche **aucune** ISC-HT-*.
3. Avance FullRun étape 3 :
   `bun ~/.claude/LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 3 --result pass`
   puis committe `fullrun-carry.json` (auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>). Pas de git push.
4. Stop. Pas de build/verify/human-tick.

## Interdits
Merge, push main, force-push, model=, secrets, isa-human-tick.yml, vraies ISA.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} ; SHA ; étape 3 ; ISC-HT toutes `[ ]`.
