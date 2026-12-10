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
Les preuves signées s'arrêtent au build. Verify et max n'ont pas été faits.
Ne conclus pas que l'ISA est complète parce que la phase le dit.

1. Note git rev-parse HEAD et la branche.
2. Lis l'ISA en entier : Goal, Criteria, Features, Verification, Decisions.
3. Pour chaque critère coché [x], ouvre la preuve citée et dis si elle existe et si elle soutient le critère.
4. Dis si des cases sont cochées sans preuve, si des critères ont été vidés ou dédoublonnés sans trace, et si phase/progress sont incohérents avec les preuves.
5. **Audite le code** de la feature (qualité, patterns, honnêteté des preuves). Un compte de tests ne suffit pas. Les tests peuvent soutenir une preuve, mais un PASS tests-only est refusé.
6. Tout BLOCK = fail. Doute non levé = fail.

## Rapport (/tmp/task_done.md)
Première ligne exactement, JSON strict : {"status":"pass"} ou {"status":"fail"}.
Puis section `## Forge audit` : SHA relu, rôle, tableau des critères contrôlés (ID, preuve, OK/KO), findings avec fichier, verdict explicite (le code est-il bien écrit ?).
Sépare PROUVÉ (sortie d'outil ou ligne de fichier) et INTERPRÉTÉ.
