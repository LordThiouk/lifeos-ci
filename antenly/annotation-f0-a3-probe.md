# Antenly annotation — F0 A3 sonde honnête + rejeu ISC-7 (Nix 2026-12-10 14:25 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `6e471a429a0a2896369e59a523e730d33286cdc9`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul job** (Nix : un job à la fois). Pas de Forge F0, pas de Silas, pas de Max, pas d’étape 5.

## Étape 1 — Sonde A3 honnête
Reprends le travail du journal `fullrun-logs/annot-f0-a3-probe-48559776208` (diff / assertions) et livre la preuve élargie :
1. `review-750` = union disjointe `review-v1` (600) ∪ top-up ISC-32 (150).
2. Les 600 ⊆ tirage PRNG graine `20261102`.
3. Le complément 150 est **déterministe / rejouable** (rangs `topup_isc32`) — **pas** le tirage à graine ; nomme-le clairement « complément hors tirage ».
4. Échec si un id de `review-750` n’est ni dans le tirage ni dans le complément rejoué.

**Ne coche pas A3. Ne la décoche pas.** Ne touche pas aux preuves des autres features hors le nécessaire pour la sonde.

## Étape 2 — si `test_sampling.py` a changé : rejeu ISC-7 seulement
Garde la modification. Puis rejoue **seulement** ISC-7 :
`cd api && uv run pytest tests/annotation/test_sampling.py -k same_seed`
Coche ISC-7 via `ISATool tick --evidence` **après** le vert (sinon BuildGuard stale bloque la signature / le push). Ne coche rien d’autre.

## Interdits
ISC-6, ISC-10, ISC-32, ISC-43, ISC-47 : ne pas cocher. Pas de Forge/Silas F0, pas de verify, pas de Max F9, pas d’étape 5.
Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : tests A3, A3 encore `[x]` inchangé, ISC-7 rejoué oui/non, SHA, progress.
