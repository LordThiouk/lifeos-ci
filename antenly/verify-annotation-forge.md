# Antenly annotation-tool — verify forge-audit F0 (Nix 2026-12-10 16:15 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Rôle : forge-audit uniquement, **feature F0**. Ne corrige rien.
`no_cache=true` : rejeu réel, ignore tout verdict en cache.

## Contexte tip
La sonde honnête A3 (union disjointe review-750 = review-v1 ∪ complément topup hors tirage) est sur la branche.
ISC-7 a été rejoué après ce changement. **Ne coche pas A3 et ne la décoche pas** avant cette revue.

## Interdit
Aucun commit, aucune modification, aucun tick, aucun push, aucun merge.
Tu n'écris que `/tmp/task_done.md`.
Ne touche pas l'ISA ni `.fullrun`.
Ne lis pas `evidence/`, ni aucun secret.
Timeout ou quota : écris ce qui est fait et STOP.
ISC-6/10 phase 2 ; ISC-32/43/47 validation Papa : pas des échecs ici.
Ne signe pas l'étape 5. Pas de Max F9. Pas de Silas.

## Consigne
`phase: complete` n'est pas une preuve.
1. Note `git rev-parse HEAD` et la branche.
2. Lis l'ISA pour F0 (A1–A4 et ISC liés).
3. Pour chaque critère F0 coché `[x]`, ouvre la preuve citée et dis si elle soutient le critère.
4. **Audite le code** (qualité, patterns, honnêteté), y compris la sonde A3 dans `api/tests/annotation/test_sampling.py`. Un compte de tests ne suffit pas. PASS tests-only refusé.
5. Dis explicitement si **A3 tient avec la sonde honnête** (complément ≠ tirage).
6. Tout BLOCK = fail.

## Rapport (/tmp/task_done.md)
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis `## Forge audit` : **contenu complet** (HEAD, tableau F0, findings fichier:ligne, verdict « code bien écrit ? », verdict A3+sonde).
