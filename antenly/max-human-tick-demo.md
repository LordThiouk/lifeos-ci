# Antenly human-tick démo — Max feature (lot D lifeos-ci)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.
Rôle = **Max**. Feature = celle passée au workflow (F1, F2 ou F3).
`no_cache=true` + `reject_cache_hit=true` : rejeu réel, ignore le cache des verdicts.
Lecture seule. État sur `max/<isa>/<feature>`. Tu n'écris que `/tmp/task_done.md`.

## Contexte
ISA de démonstration human-tick : 3 features. Verify×3 déjà PASS sur cette démo (lot C).
Branche de test **jamais fusionnée**. Ne lance pas `isa-human-tick.yml`.
Ne touche à aucune vraie ISA (#40, #41, #50, #52, #53).
Ne modifie pas `phase:` de l'ISA.

## Règle [scope:human]
Claims `[scope:human]` **restent non cochées** (PENDING_HUMAN). Ce n'est **pas** un motif de BLOCK Max feature.

## Interdit
Aucun commit produit, aucun tick, aucun push, aucun merge, aucun param `model=`.
Tu n'écris que `/tmp/task_done.md`. Ne lis pas de secrets.

## Consigne
1. Note HEAD et branche.
2. Lis l'ISA pour **la seule feature** demandée.
3. Confirme que les 3 verify (code-review, forge-audit, silas) sont cohérents avec un GO pour cette feature (hash ISC courant).
4. GO/NO-GO Max pour cette feature uniquement. Vraie revue, pas un PASS vide.

## Rapport `/tmp/task_done.md`
- 1re ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis : SHA, feature, tableau ISC | verdict | preuve (human = PENDING_HUMAN), `VERDICT: PASS` ou `VERDICT: BLOCK`.
