# Antenly annotation-tool — verify feature (Nix 2026-12-10 18:40 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `f8c64df3`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Rôle = celui du workflow (**code-review** / **Forge audit** / **Silas**). Feature = celle passée au workflow.
`no_cache=true`. Ne corrige rien. Lecture seule. Tu n'écris que `/tmp/task_done.md`.

## Contexte
F0 déjà revu (CR, Forge, Silas). F1 : code-review PASS, Forge PASS.
Points **gardés pour avant F9** (ne pas corriger, ne pas rouvrir comme BLOCK ici) :
- Silas F0 moyens : reviewed_ids/model_only ; porte d'auteur au gel ; graine non liée ; troncature avant O_NOFOLLOW
- Forge F1 : W-1 (durées négatives / n=0), W-2 (commandes Verification)

ISC-6/10 phase 2 ; ISC-32/43/47 Papa : pas des échecs ici.
Ne signe pas l'étape 5. Pas de Max F9.

## Consigne
1. Note HEAD et branche.
2. Lis l'ISA pour la feature demandée.
3. Selon le rôle :
   - **code-review** : qualité du code ; section `## Code review` + verdict bien/mal écrit. PASS tests-only refusé.
   - **Forge audit** : honnêteté ISA/preuves ; section `## Forge audit` + verdict. PASS tests-only refusé.
   - **Silas** : sécurité seulement ; section `## Sécurité` (ou audit Silas) + verdict. Critique/élevé non corrigé = fail.
4. Contenu **complet** de la revue dans `/tmp/task_done.md`.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis la section de rôle avec le contenu complet.
