# Antenly human-tick démo — verify feature (lot C lifeos-ci)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.
Rôle = celui du workflow (**code-review** / **Forge audit** / **Silas**). Feature = celle passée au workflow (F1, F2 ou F3).
`no_cache=true` + `reject_cache_hit=true` : rejeu réel, ignore le cache des verdicts.
Ne corrige rien. Lecture seule. Tu n'écris que `/tmp/task_done.md`.

## Contexte
ISA de démonstration human-tick (lot A) : 3 features, cases human et non-human.
Branche de test **jamais fusionnée** vers main. Ne lance pas `isa-human-tick.yml`.
Ne touche à aucune vraie ISA (#40, #41, #50, #52, #53).

## Interdit
Aucun commit, aucune modification, aucun tick, aucun push, aucun merge.
Tu n'écris que `/tmp/task_done.md`.
Ne lis pas de secrets. Aucune minute antenly hors ce verify lecture seule.

## Consigne
1. Note HEAD et branche.
2. Lis l'ISA pour la feature demandée uniquement (ISC, fichiers, preuves injectés ci-dessous).
3. Selon le rôle :
   - **code-review** : qualité du code / cohérence ISA ; section `## Code review` + verdict. PASS tests-only refusé.
   - **Forge audit** : honnêteté ISA/preuves ; section `## Forge audit` + verdict. PASS tests-only refusé.
   - **Silas** : sécurité seulement ; section `## Sécurité` + verdict. Critique/élevé non corrigé = fail.
4. Contenu **complet** de la revue dans `/tmp/task_done.md`.

## Rapport `/tmp/task_done.md`
- 1re ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis : SHA relu, rôle, feature, tableau ISC | verdict | preuve, et pour un fail la liste précise des points bloquants.
- Quota, timeout ou erreur harnais : `{"status":"fail"}` avec ce qui a été vérifié.
