# Antenly fr-04 — Build Option A (2026-12-22)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Repars du code existant : GARDE les commits `f8b4919` et `9493edb` (WIP) et le commit Serena `70f0cfd` ; ne réécris pas l'historique. Lis le plan et la Dispatch Map de Serena dans l'ISA : 0 écran, uniquement des features `code`.

## À implémenter (Option A consignée dans ISA.md)
1. **ISC-5** : vraie fusion / lissage de frontières CPU (regroupement des frontières proches, lissage temporel, absorption des runs minoritaires), pas seulement la fusion de segments adjacents de même classe. Calibration UNIQUEMENT sur le split train (graine 20261102).
2. **Classifieur supervisé léger** (`parole` / `musique` / `pub`, drapeau `overlap`) entraîné UNIQUEMENT sur le split train, zéro fuite train/test. Ajoute la **sauvegarde et le chargement d'un artefact modèle** pour classer de l'audio neuf en production, sans dépendre du manifeste de labels à l'inférence. Test de non-régression : l'artefact rechargé donne les mêmes prédictions.
3. **Reports Phase 2 à respecter** (ne rien fabriquer, ne rien cocher) : ISC-4, ISC-6, ISC-12, et le seuil de rappel 85 % sur `jingle` (la classe reste dans le schéma ISC-1).

## Preuves
Exécute les tests unitaires (`api/tests/segmentation`), `ruff`, et toutes les évaluations faisables avec `--predictions` sur le split test ; consigne les chiffres exacts. Ne coche une ISC que si la mesure réelle passe son seuil. Indique clairement ce qui n'a pu être exécuté (ex. `inaSpeechSegmenter` ou corpus absents).

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Code produit uniquement dans `api/` et `scripts/` ; pas de fichier de travail hors `MEMORY/WORK/`.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
