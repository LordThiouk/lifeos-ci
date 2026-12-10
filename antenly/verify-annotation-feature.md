# Antenly annotation-tool — verify Forge audit F1 (Nix 2026-12-10 17:45 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `f8c64df3`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Rôle : **Forge audit** uniquement, **feature F1**. Ne corrige rien.
`no_cache=true` : rejeu réel, ignore tout verdict en cache.

## Contexte
code-review F1 : **bien écrit, PASS**. Pas de retour au build de F1.
Quatre points moyens Silas **gardés pour avant F9** (ne les corrige pas, ne les rouvre pas ici) :
1. `reviewed_ids` et `model_only`
2. porte d'auteur au gel
3. graine non liée au tirage
4. troncature avant `O_NOFOLLOW`

## Interdit
Aucun commit, aucune modification, aucun tick, aucun push, aucun merge.
Tu n'écris que `/tmp/task_done.md`.
Ne touche pas l'ISA ni `.fullrun`.
Ne lis pas `evidence/`, ni aucun secret.
Timeout ou quota : écris ce qui est fait et STOP.
ISC-6/10 phase 2 ; ISC-32/43/47 validation Papa : pas des échecs ici.
Ne signe pas l'étape 5. Pas de Max F9. Pas de code-review/Silas dans ce job.

## Consigne — Forge audit F1 seulement
`phase: complete` n'est pas une preuve.
1. Note `git rev-parse HEAD` et la branche.
2. Lis l'ISA pour F1 (ISC-1, ISC-2, ISC-3, ISC-38 et code lié).
3. **Audite le code** (honnêteté ISA / preuves), **pas un compte de tests**. Dis si le code est bien écrit, avec preuve (fichier / critère). PASS tests-only refusé.
4. Section `## Forge audit` + verdict explicite.

## Rapport (/tmp/task_done.md)
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis `## Forge audit` : **contenu complet** (HEAD, findings fichier:ligne, verdict).
