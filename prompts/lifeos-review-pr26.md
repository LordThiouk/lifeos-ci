# Tâche : revue de code lecture seule — PR #26 seule (lifeos)

Dépôt déjà cloné : LordThiouk/lifeos (ne pas modifier la branche du checkout).
Revue **lecture seule** de la PR #26 : `fix/buildguard-humantick-exempt-20261201` → `main`. Une seule PR dans ce job.

## Contexte

`buildGuard()` (LIFEOS/TOOLS/FullRunBuildGuard.ts) exigeait un `[@sha]` sur toute claim ISC cochée dès que l'ISA est en mode strict, mais `ISATool.ts human-tick` (ratification humaine `[scope:human — raison]`, signée HMAC-SHA256) n'écrit jamais de `[@sha]` — ce qui bloquait `verify` définitivement dès qu'une ISA contenait une claim human-tick (ex. ISC-50, présente sur les 3 lots Galass). La PR #26 corrige ça par 4 changements + tests.

## Interdit
- Aucune modification de fichier, aucun commit, aucun push, aucun force-push, aucun merge, aucune PR, aucun déploiement, jamais main/master.
- Aucun `git checkout` qui déplace HEAD si tu peux t'en passer : `git fetch` puis `git diff` entre les refs `origin/…`.
- N'affiche jamais de token, de clé hex ou de secret. Si un secret apparaît dans un diff, signale uniquement le chemin et le type, jamais la valeur.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build`. Arrête-toi après deux recherches vides.
- Pas de `sudo`.
- N'affiche jamais le diff complet d'un coup : `--stat` d'abord, puis fichier par fichier avec `git diff ... -- <fichier>`.

## Marche à suivre
1. Vérifie que `origin/main` et `origin/fix/buildguard-humantick-exempt-20261201` existent.
2. `git diff --stat origin/main...origin/fix/buildguard-humantick-exempt-20261201`, puis lis chaque fichier séparément (5 modifiés : FullRunBuildGuard.ts, FullRunCarry.ts, FullRunEval.ts, FullRunPreflight.ts, ISATool.ts ; 2 nouveaux : HumanTick.ts, FullRunBuildGuardHumanTick.test.ts).
3. Points obligatoires :
   - **HumanTick.ts** : la logique clé/signature/format est-elle fidèle à ce qu'avait `ISATool.ts` avant extraction (pas de changement de comportement) ? Pas de cycle d'import (`ISATool.ts` importe `headShort` depuis `FullRunBuildGuard.ts` ; `HumanTick.ts` ne doit importer ni l'un ni l'autre).
   - **FullRunBuildGuard.ts → humanTickExempt()** : fail-closed correct —
     - clé `ISA_STAMP_KEY` présente et valide → signature revérifiée via `verifyHumanTick`, jamais de confiance aveugle ;
     - clé présente mais mal formée (regex hex échoue) → toujours bloquée, **aucun** repli sur la forme ;
     - clé absente → confiance de forme (ligne `HUMAIN — … [human-sig:...]` présente) **uniquement** si la claim est `[scope:human]` (`isHumanScoped`) — une claim non human-scoped avec une ligne au format HUMAIN doit rester bloquée dans tous les cas.
   - **FullRunEval.ts** (case "build") : utilise-t-il bien `checkedIscIds(text)` (périmètre non filtré par feature), le même que `FullRunCarry.proveStart` à la porte verify — pour qu'un build-sign scoppé à une feature ne puisse plus « passer » sur une claim qu'un verify non scoppé bloquerait ensuite ?
   - **FullRunCarry.ts** : la condition reste-t-elle `if (t > 4)` (jamais `t === 4` lui-même) ? C'est volontaire : un start à build doit pouvoir rejouer une preuve périmée. Vérifier que `FullRunStartStep.test.ts` n'est pas contredit par le diff.
   - **FullRunPreflight.ts** : le résumé `build_guard` publié (`unanchored`/`stale`, compteurs seulement) ne contient jamais d'ID de claim ni de chemin de fichier, y compris sans `--details`.
   - **Tests** : `FullRunBuildGuardHumanTick.test.ts` couvre-t-il réellement chaque cas (signature valide/exemptée, clé absente/confiance de forme, claim non-humaine toujours bloquée, signature invalide, clé mal formée) ? Les assertions sont-elles de vraies vérifications de comportement (pas des tests qui passeraient même sans le correctif) ?
   - Pas de secret ni de clé hex réelle dans le diff.
4. Verdict : `APPROVE` si rien de bloquant, sinon `CHANGES` avec `fichier:ligne — raison`.

## Rapport final (obligatoire)
Dès que tu as fini la revue, écris cette ligne seule :

VERDICT PR26: APPROVE
ou
VERDICT PR26: CHANGES

Puis la liste courte des points bloquants s'il y en a. Ne t'arrête jamais sans avoir écrit la ligne VERDICT ; si tu manques de temps, écris le verdict sur ce que tu as lu en précisant « partiel ».
