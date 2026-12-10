# Antenly annotation-tool — verify forge-audit, lecture seule

Dépôt antenly, branche isa/annotation-close-2026-11-26, tête attendue 689d626e93e8.
ISA : MEMORY/WORK/2026-11-02-annotation-tool/ISA.md.
Rôle : forge-audit uniquement. Ne corrige rien.

## Interdit
Aucun commit, aucune modification de fichier, aucun tick, aucun push, aucun merge.
Tu n'écris que /tmp/task_done.md.
Ne touche pas l'ISA ni .fullrun.
Ne lis pas evidence/, ni aucun secret.
Timeout ou quota : écris ce qui est fait et STOP.

## Consigne
La ligne « phase: complete » de l'ISA n'est pas une preuve.
1. Note git rev-parse HEAD et la branche.
2. Lis l'ISA : Goal, Criteria, Features, Verification, Decisions.
3. Pour chaque critère coché [x], ouvre la preuve citée et dis si elle existe et soutient le critère.
4. Cases sans preuve, critères vidés/dédoublonnés, phase/progress incohérents.
5. **Audite le code** (qualité, patterns, honnêteté). Un compte de tests ne suffit pas. PASS tests-only refusé.
6. Tout BLOCK = fail.

## Rapport (/tmp/task_done.md)
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis `## Forge audit` : SHA, tableau critères, findings avec fichier, verdict (code bien écrit ?).
