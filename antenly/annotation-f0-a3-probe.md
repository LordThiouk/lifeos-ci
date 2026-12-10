# Antenly annotation — F0 A3 sonde sur la branche (Nix 2026-12-10 15:20 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `6e471a429a0a2896369e59a523e730d33286cdc9`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul job** (pas de rejeu ISC-7 ici). Pas de Forge F0, pas de Silas, pas de Max, pas d’étape 5.

## Objectif
Écrire la **sonde honnête** et **la garder sur la branche**, même si ISC-7 devient périmé.
**Ne bloque pas** la publication pour rejouer ISC-7 dans ce job — ISC-7 est un job **séparé** ensuite.

Journal utile (chiffré, branche antenly) : `fullrun-logs/annot-a3-probe-1425-48567356304` et l’ancien `fullrun-logs/annot-f0-a3-probe-48559776208`. Reprends l’intention si lisible ; sinon reconstruis la preuve.

## Preuve A3 (honnête)
1. `review-750` = union disjointe `review-v1` (600) ∪ complément / top-up ISC-32 (150).
2. Les 600 ⊆ tirage PRNG graine `20261102`.
3. Le complément 150 est **déterministe / rejouable** (`topup_isc32`) — **pas** le tirage à graine ; nomme-le clairement « complément hors tirage ».
4. Échec si un id de `review-750` n’est ni dans le tirage ni dans le complément rejoué.

## Publication avant la fin (important)
1. Écris / mets à jour les tests (ex. `api/tests/annotation/test_sampling.py`) et **commit tôt** (dans les ~5 premières minutes) pour que le démon wippush pousse sur la branche ISA **avant** la signature carry.
2. **Ne rejoue pas ISC-7** et **ne le coche pas** dans ce job.
3. **Ne coche pas A3. Ne la décoche pas.**
4. Puis `task_done` ; accepte que BuildGuard puisse refuser la signature carry (ISC-7 stale) — la sonde doit déjà être sur la branche via wip.

## Interdits
ISC-6, ISC-10, ISC-32, ISC-43, ISC-47 : ne pas cocher. Pas de Forge/Silas F0, pas de verify, pas de Max F9, pas d’étape 5.
Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : tests A3, commit poussé oui/non, A3 encore `[x]`, ISC-7 non rejoué, SHA tip.
