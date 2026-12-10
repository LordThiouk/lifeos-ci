# Antenly annotation — Build F0 A3 après Forge BLOCK (Nix 2026-12-10 12:50 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `6e471a429a0a2896369e59a523e730d33286cdc9`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut : A3 (F0)**. Pas de F6, pas de verify, pas de Max.

## Constat Forge (BLOCK)
Le périmètre mesuré officiel `review-750` = `review-v1` ∪ top-up ISC-32. **121/150** du top-up ∉ tirage PRNG graine 20261102. La sonde A3 (`test_sampling.py -k no_manual_filter`) ne couvre que `review-v1`. Le sceau a `"sampling": null`.

## À faire (borné)
1. Élargir la preuve A3 aux **750** : rejouer l'union `review-v1` + top-up (script `topup_isc32.py` / artefact de rangs) depuis la graine, et faire échouer si un relu officiel n'est pas dans le plan documenté.
2. Attester la procédure au gel : `sampling` non nul sur le sceau **ou** artefact de plan versionné cité par la preuve (sans inventer de mesure).
3. Si le texte A3 doit nommer explicitement le top-up à cibles fixées : amendement **ISATool only**.
4. Faire passer les tests A3. Recocher **A3 seulement** via `ISATool tick --evidence` **après** les tests verts. Ne plus toucher aux fichiers après le tick.

**Ne coche / décoche pas** ISC-6, 10, 32, 43, 47. Ne signe pas l'étape 5. Pas de Max F9. N'écris pas le carry à la main. Ne recolle pas un SHA.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, close.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, A3, couverture 750).
