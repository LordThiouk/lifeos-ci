# Décision produit/architecture de Papa (2026-12-22) — fr-04-segmentation (PR #100)

Décision explicite de Papa : **on privilégie l'existant et on ne réinvente pas la roue.**
Le moteur heuristique pur numpy écrit précédemment dans `segmenter.py` a mesuré **29,375 %** d'exactitude et **F1 = 0,000205** sur les frontières (bien pire que le pré-annotateur existant à 58,1 %).

## Direction retenue pour Serena puis Build
1. **Réutiliser le pré-annotateur `ina` existant** (`inaSpeechSegmenter` + pipeline `scripts/corpus/preannot/` déjà présent dans le dépôt : `rep.py` pour répétitions pub/jingle, `postfilter.py` pour absorption < 1 s, `overlap.py` pour `overlap_music_speech`).
2. **Ne plus bannir `inaSpeechSegmenter` ni modèle pré-entraîné** : autoriser explicitement `inaSpeechSegmenter` (ou sa couche existante dans le projet) dans le plan Serena et dans `api/pyproject.toml` si besoin, en vérifiant la licence permissive (MIT) et la compatibilité CPU sur le runner GitHub Actions (`ubuntu-latest`, `ffmpeg 8.0.1` présent).
3. Brancher `segmenter.py` sur ce socle `ina` + `rep.py` + `postfilter.py` + `overlap.py` + `emission.py`, puis générer les prédictions sur le **split test (36 fichiers)** et lancer tous les évaluateurs avec `--predictions <fichier>` (`ISC-2`, `ISC-3`, `ISC-5`, `ISC-6`, `ISC-10`, `ISC-11`).
4. Mettre à jour `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` uniquement via `bun LIFEOS/TOOLS/ISATool.ts` (JAMAIS à la main). Ne jamais fabriquer ni cocher `ISC-4` (aucun label `langue=wo` dans le corpus) ni `ISC-12` si bloqué côté corpus/annotation.
5. Règles strictes : jamais de `git push` ni `git merge` dans l'agent.