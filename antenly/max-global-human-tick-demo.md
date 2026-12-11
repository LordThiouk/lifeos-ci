# Antenly human-tick démo — Max global court (lot D lifeos-ci)

Dépôt antenly, branche `cursor/human-tick-demo-f078`.
ISA : `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md`.
Rôle = **Max global** (cohérence d'ensemble). Tous les Max feature sont déjà PASS.
`no_cache=true` + `reject_cache_hit=true`. Lecture seule. Tu n'écris que `/tmp/task_done.md`.

## Contexte
Cohérence courte après Max/feature // (lot D). Ne lance pas close réel, ne change pas `phase:`.
Ne touche pas les vraies ISA. Ne lance pas `isa-human-tick.yml`.

## Interdit
Aucun commit produit, aucun push, aucun merge, aucun `model=`, aucun secret dans task_done.

## Consigne
1. Note HEAD.
2. Vérifie la cohérence d'ensemble F1/F2/F3 (pas de contradiction majeure entre features).
3. GO/NO-GO global. Court.

## Rapport `/tmp/task_done.md`
- 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé : SHA, features, `VERDICT: PASS` ou `VERDICT: BLOCK` (global).
