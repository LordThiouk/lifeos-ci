# Antenly annotation — F0 A3 job 1/N : élargir la sonde (Nix 2026-12-10 13:45 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `6e471a429a0a2896369e59a523e730d33286cdc9`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul petit job** (premier d'une découpe). Pas de F6, pas de verify, pas de Max, pas de Silas.

## Diagnostic (lecture seule, déjà établi)
- Périmètre officiel mesuré : `review-750` = `review-v1` (600) ∪ complément `review-topup-isc32` (150).
- Les 600 de `review-v1` ⊆ tirage PRNG graine `20261102`.
- Le complément 150 est **déterministe / rejouable** (`topup_isc32.py`, cibles par classe), **mais ce n'est pas le tirage à graine** et ce n'est **pas** le recensement complet du corpus (N≈29 678).
- La sonde A3 actuelle (`test_sampling.py -k no_manual_filter`) ne couvre que `review-v1` → Forge BLOCK.

## Job 1 seulement — sonde / preuve
Élargir **uniquement** la preuve A3 (tests) pour le périmètre officiel **sans mentir** :
1. Prouver `review-750` = union disjointe `review-v1` ∪ top-up 150.
2. Prouver les 600 ⊆ tirage graine 20261102.
3. Prouver le complément 150 **rejouable** depuis le script/artefact de rangs (même ids).
4. **Ne pas** présenter le complément comme le tirage à graine. Nommer clairement « complément déterministe hors tirage » / top-up.
5. Faire échouer si un id de `review-750` n'est ni dans le tirage ni dans le complément rejoué.

**Ne coche pas A3 dans ce job** (la preuve seule d'abord ; tick = job suivant). Ne touche pas aux preuves des autres features. Ne modifie pas le sceau freeze-750 ici. Pas d'ISATool tick.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Forge, Silas, Max F9, étape 5, ISC-6/10/32/43/47.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, tests A3 élargis, A3 encore `[x]` inchangé ou état).
