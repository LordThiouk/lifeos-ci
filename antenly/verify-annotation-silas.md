# Antenly annotation-tool — verify Silas F0 (Nix 2026-12-10 16:55 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `f8c64df3`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Rôle : **Silas** uniquement, **feature F0**. Ne corrige rien.
`no_cache=true` : rejeu réel, ignore tout verdict en cache.

## Contexte tip
Forge F0 : **PASS**. A3 tient par le recensement complet des 750 (décision Papa 2026-12-08).
Réserves Forge (ne change pas A3) : la sonde n'est pas reliée à la preuve ISA ; elle ne vérifie pas le sceau.
**Ne coche pas A3 et ne la décoche pas.**

## Interdit
Aucun commit, aucune modification, aucun tick, aucun push, aucun merge.
Tu n'écris que `/tmp/task_done.md`.
Ne touche pas l'ISA ni `.fullrun`.
Ne lis pas `evidence/`, ni aucun secret.
Timeout ou quota : écris ce qui est fait et STOP.
ISC-6/10 phase 2 ; ISC-32/43/47 validation Papa : pas des échecs ici.
Ne signe pas l'étape 5. Pas de Max F9. Pas de Forge (déjà fait).

## Consigne — sécurité seulement
`phase: complete` n'est pas une preuve.
1. Note `git rev-parse HEAD` et la branche.
2. Lis l'ISA pour F0 (A1–A4 et ISC liés).
3. **Juge la sécurité** du code et des artefacts F0 (authz, injection, fuite de données, intégrité du sceau/manifeste, chemins d'écriture, secrets). Un compte de tests ne suffit pas. PASS tests-only refusé.
4. Dis si un défaut de sécurité impose un retour au build de F0.
5. Tout BLOCK sécurité = fail.

## Rapport (/tmp/task_done.md)
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis `## Silas audit` : **contenu complet** (HEAD, findings fichier:ligne, verdict sécurité, avis sur retour build ou non).
