# Antenly human-tick démo — completeness_pre fill (lot C)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.

Ton rôle : **Algorithm**, étape FullRun `completeness_pre` uniquement.
Écriture ISA **uniquement via ISATool.ts** (jamais d'édition manuelle du markdown).

## But
Rendre CheckCompleteness PASS sur cette ISA démo, sans avancer le build ni cocher de claims.

## Faire (minimal)
1. Via ISATool, remplir brièvement les sections vides : Problem, Vision, Out of Scope, Constraints (texte démo, 1–3 phrases chacune). Goal/Claims/Test Strategy/Features existent déjà — ne les casse pas.
2. Via ISATool, ajouter **une** anti-claim démo (ex. « ne pas fusionner cette branche dans main »).
3. Ne coche **aucune** case ISC-HT-* (human et non-human restent `[ ]`).
4. Ne lance pas verify, build, human-tick, Serena, Max.
5. Ne touche aucune autre ISA (#40/#41/#50/#52/#53).

## Interdits
Pas de merge, push main, force-push, `model=`, secrets, `isa-human-tick.yml`.
Auteur commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>` (si commit).

## /tmp/task_done.md
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
Puis : SHA, sections remplies, anti-claim ajoutée, toutes ISC-HT encore `[ ]`.
