# Antenly annotation — build F3 après Forge FAIL (Nix 2026-12-10 19:20 Dakar)

Branche `cursor/annot-f3-build-1920-618d` @ `f8c64df3` (ne pousse PAS sur `isa/annotation-close-2026-11-26` directement pour d'autres jobs).
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`. Feature **F3 · Tirage**.

Ton rôle : **Forge**, phase build. **Corrige seulement** ce que Forge F3 a trouvé (annot-f3-forge-1840) : **honnêteté ISA** — ISC-8 et ISC-36 sont cochées `[x]` alors que l'ISA les dit DEFERRED-HUMAN / non cochables par le build.

## À faire
1. Lis le rapport Forge F3 (échec réel) : cases ISC-8 et ISC-36 cochées à tort.
2. Via **ISATool uniquement** : ne décoche une case que si la preuve manque vraiment (critère DEFERRED-HUMAN / non cochable). Aligne le texte et les cases sur la règle ISA.
3. Ne touche pas ISC-6, ISC-10 (phase 2), ISC-32, ISC-43, ISC-47 (Papa).
4. Ne corrige pas les points moyens Silas F0 ni W-1/W-2 Forge F1.
5. Pas de verify, pas d'étape 5, pas de Max, pas de soaks.

## Interdits
Pas merge/main/force-push/model=/task.yml ISA/carry à la main/signature humaine inventée/SHA recollé.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : ce qui a été corrigé ; état ISC-8 et ISC-36 après ; SHA/tip.
