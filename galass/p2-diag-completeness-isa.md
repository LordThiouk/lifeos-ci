# Diagnostic LECTURE SEULE — complétude + préflight d'une ISA (aucun commit)

Dépôt cible et branche = ceux du job (branche `integration/*`). ISA = `IN_ISA` (section `## ISA` ci-dessous). Ne lis ni ne modifie aucune autre ISA du dépôt.

## Interdit
Aucun commit, aucune modification de fichier suivi, aucun `ISATool tick/untick/replace/set/adopt`, aucun push, aucun merge. Tu n'écris QUE `/tmp/task_done.md`. Aucun secret ni IP dans le rapport. Timeout/quota → écrire ce qui est fait et STOP.

## Étapes (commandes courtes, < 90 s chacune)
1. `git rev-parse HEAD` ; `git status --porcelain` (doit être vide).
2. `bun ~/.claude/LIFEOS/TOOLS/CheckCompleteness.ts <ISA> --json` : recopie TEL QUEL le JSON (status, gaps[], sections manquantes/vides, anti-claims comptées, progress).
3. `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step verify --chain-phase verify --details` ; puis la même commande avec `--start-step build --chain-phase build --details` ; puis `--start-step completeness_pre --chain-phase plan --details` si les deux premières redescendent. Recopie pour chaque : exit code, `got`, `source`, raisons, compteurs (`open_in_scope`, `frozen_out`, périmées, sans [@sha]).
4. `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify <ISA>` : exit code.
5. Liste exacte des claims `- [ ]` ouvertes (ID + 1re ligne) et, pour chacune, si elle porte un marqueur `[scope:…]` valide.
6. Liste des titres `## ` en double ou hors ordre, des lignes mal formées (`- - [ ]`, ID dupliqué) et des sections requises vides ou absentes (Problem, Vision, Out of Scope, Constraints, Goal, Test Strategy, Features, anti-claim).

## Rapport (`/tmp/task_done.md`)
Première ligne exactement `{"status":"pass"}` si les commandes ont été exécutées et lues (même si l'ISA a des gaps), `{"status":"fail"}` si une commande n'a pas pu tourner. Puis : SHA, sorties brutes des étapes 2–4 (tronquées à 150 lignes chacune), listes des étapes 5–6. Séparer PROUVÉ (sortie d'outil) et INTERPRÉTÉ. Dernière ligne : `VERDICT: PASS` ou `VERDICT: FAIL` cohérente avec la première.
