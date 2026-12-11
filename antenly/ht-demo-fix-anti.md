# Antenly human-tick démo — corriger ANTI-1 format (lot C)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.

Ton rôle : task. Écriture **uniquement via ISATool.ts**.

## Faire
1. Retirer la ligne checkbox `- [ ] ANTI-1: Anti: …` sous ## Claims (elle bloque la porte verify comme claim ouverte).
2. Ajouter une section `## Anti-claims` avec une puce **sans checkbox** : `- Anti: ne pas fusionner cette branche dans main.`
3. Ne coche / décoche aucune ISC-HT-*.
4. Pas de verify/build/human-tick.

## Interdits
Merge, push main, model=, secrets, isa-human-tick.yml, vraies ISA.

## /tmp/task_done.md
{"status":"pass"} ; ANTI hors checkbox ; ISC-HT inchangées.
