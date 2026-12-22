# Antenly fr-04 — Serena (Architect) : consigner l'Option A et réaligner plan + Dispatch Map (2026-12-22)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`. ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Ton rôle : **Serena (Architect)**, étape plan uniquement. Les 2 commits `wip(autosave)` (`f8b4919`, `9493edb`) sont GARDÉS tels quels : ne les modifie pas, ne les réécris pas.

## Décision produit Option A (validée par Papa, à consigner dans ISA.md)
Toute édition de `ISA.md` passe OBLIGATOIREMENT par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main). Consigne, dans la section Decisions et dans le plan :
1. Socle CPU : `inaSpeechSegmenter` + `scripts/corpus/preannot/`.
2. **ISC-5** : vraie fusion / lissage de frontières CPU (pas seulement la fusion de segments adjacents de même classe), calibrée uniquement sur le split train. Le build doit l'implémenter.
3. Classifieur supervisé léger entraîné UNIQUEMENT sur le split train (graine 20261102), classes `parole` / `musique` / `pub` et drapeau `overlap`, AVEC sauvegarde et chargement d'un artefact modèle pour classer de l'audio neuf en production (pas seulement évaluer sur le manifeste). Aucun label du split test à l'entraînement.
4. Reports explicites en Phase 2 (ne pas bloquer la Phase 1, ne fabriquer aucune mesure) : ISC-4 (wolof, 0 segment `wo`), ISC-6 (type d'émission, absent du PRD), ISC-12 (P95 humain déjà figé à 666 ms), et le seuil de rappel 85 % sur `jingle` (classe conservée dans le schéma ISC-1, 4 échantillons seulement en test).

## Plan et Dispatch Map
- Mets à jour le plan et la Dispatch Map : 0 écran, uniquement des features `code`, aucun claim `ui`.
- Ancres fichier:ligne, commande de preuve par ISC, dépendances entre vagues. Termine par la ligne « PLAN: COMPLET » dans la section du plan.

## Interdits
Aucun fichier de code produit modifié (pas de `api/`, `scripts/`, `engine/`). Ne coche aucune ISC. Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
Auteur du commit : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
