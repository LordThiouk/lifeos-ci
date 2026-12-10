# Antenly annotation-tool — verify forge-audit F0, lecture seule (Nix 12:50)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `6e471a429a0a2896369e59a523e730d33286cdc9`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Rôle : forge-audit uniquement, **feature F0**. Ne corrige rien.

## Interdit
Aucun commit, aucune modification, aucun tick, aucun push, aucun merge.
Tu n'écris que `/tmp/task_done.md`.
Ne touche pas l'ISA ni `.fullrun`.
Ne lis pas `evidence/`, ni aucun secret.
Timeout ou quota : écris ce qui est fait et STOP.
ISC-6/10 phase 2 ; ISC-32/43/47 validation Papa : pas des échecs ici.
Ne signe pas l'étape 5. Pas de Max F9.

## Consigne
`phase: complete` n'est pas une preuve.
1. Note `git rev-parse HEAD` et la branche.
2. Lis l'ISA pour F0 (A1–A4 et ISC liés).
3. Pour chaque critère F0 coché `[x]`, ouvre la preuve citée et dis si elle soutient le critère.
4. **Audite le code** (qualité, patterns, honnêteté). Un compte de tests ne suffit pas. PASS tests-only refusé.
5. Tout BLOCK = fail.

## Rapport (/tmp/task_done.md)
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis `## Forge audit` : contenu complet (SHA, tableau, findings fichier:ligne, verdict « code bien écrit ? »).
