# Antenly fr-04 — Build sur le vrai audio (2026-12-22)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Repars du code et de l'historique existants (ne réécris rien). Plan et Dispatch Map de Serena dans l'ISA : 0 écran, features `code` uniquement.

## Le vrai audio est monté
Les 170 fichiers `.opus` annotés de `review-750` sont téléchargés AVANT toi dans le dossier de la variable d'environnement `CORPUS_DIR` (mêmes chemins relatifs que le champ `file` de `data/annotation/review-750/manifest-review-750.json`). Aucun jeton dans ton environnement : ne télécharge rien, n'affiche aucun secret.
- Le code lit `ANTENLY_CORPUS_AUDIO` (cf. `api/tests/annotation/conftest.py`) : `export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"`, et passe `--audio-root "$CORPUS_DIR"` aux outils qui le prennent. Si `CORPUS_DIR` est vide ou absent, dis-le dans les preuves et ne fabrique aucune mesure.

## Budget : 60 min, le calcul audio est le goulot (le run précédent a coupé à 28 min)
- **Parallélise l'extraction des features** sur TOUS les cœurs (`nproc`), avec `ProcessPoolExecutor` / `multiprocessing` (le segmenteur en a déjà un : réutilise-le, `max_workers=os.cpu_count()`). Extrais chaque fichier UNE seule fois et mets les features en cache.
- **Tout intermédiaire va sous `/tmp/`** (features, caches, prédictions, modèle entraîné). JAMAIS dans le dépôt git, **ne commite jamais `predictions.json`** ni aucun cache. Avant chaque commit : `git status --porcelain` ne doit lister que du code, des tests et `ISA.md` ; sinon `git restore --staged`/supprime.
- Lance les gros calculs en arrière-plan avec sortie dans `/tmp/*.log`, et consulte le log ; une commande bash ne doit jamais dépasser 120 s en avant-plan.

## Split sans fuite (obligatoire)
Split par fichier, graine `20261102` : **134 fichiers train, 36 fichiers test** (574 segments train, 176 test ; 71 segments parole en test). Aucun fichier des deux côtés ; vérifie-le par une assertion et consigne-la.
1. Entraîne le classifieur UNIQUEMENT sur les 134 fichiers train ; `save_model(..., "/tmp/...")`.
2. `load_model` puis prédis et évalue UNIQUEMENT sur les 36 fichiers test : **ISC-2, ISC-3** (jingle), **ISC-6** (`emission_type`, renseigné sur les 750 segments : évalue-le sur les 71 segments parole du test), **ISC-10** (superposition `overlap`), **ISC-11** (par classe ET par station).
3. Scores actuels sur le test (36 fichiers / 176 segments) : ISC-2 73,1 % (seuil 90 %) ; ISC-3 musique 85,7 % OK / parole 80,3 % / pub 27,3 % / jingle 0 % (85 % chacune) ; ISC-6 47,9 % (85 %) ; ISC-11 écart stations 35,3 pts (≤ 5 pts, erreur ≤ 10 %). **Ne retombe PAS sur un softmax linéaire simple** (plafonne à 73 %). Explore et valide en CV 5 plis groupés par fichier, sur le TRAIN uniquement, des leviers CPU nettement plus forts :
   a) **pub / jingle (ISC-3, ISC-2, ISC-11)** — features adaptées radio : durée du segment ; contexte des segments voisins (±1/±2 : transitions musique/parole, durées avant/après) ; ratios détaillés `inaSpeechSegmenter` (parole/musique/silence) ; dynamique d'énergie et compression (RMS, crest factor, ZCR, flatness spectrale : les pubs sont très compressées) ; si utile, un signal de récurrence/similarité calculé strictement sur les fichiers train.
   b) **emission_type (ISC-6, 6 classes sur la parole)** — features prosodiques/temporelles sur fenêtre plus large : modulation d'énergie, distribution des pauses/silences, variance de F0, contraste spectral, MFCC + delta + delta-delta, contexte temporel, pour séparer prière / journal / débat / magazine.
   c) **Modèles et rééquilibrage** — modèles CPU non linéaires rapides et calibrés (`HistGradientBoostingClassifier`, `ExtraTrees`/`RandomForest`, `MLP`, stacking léger) ; poids de classes et seuils de décision optimisés en CV train pour remonter pub/jingle sans casser musique/parole ; normalisation par station pour réduire l'écart d'ISC-11.
   d) Ne règle JAMAIS rien en regardant le test ; ré-évalue UNE fois sur le test à la fin. Ne baisse aucun seuil.
   e) `save_model` / `load_model` propres pour l'inférence de production ; tous modèles et caches sous `/tmp/`, jamais commités.
4. Coche via `bun LIFEOS/TOOLS/ISATool.ts tick --isc ISC-N --evidence "<chiffres exacts, n, IC>"` UNIQUEMENT les ISC dont le seuil est prouvé sur le test, puis commite. Un seuil qui échoue reste ouvert, chiffres exacts consignés ; n'invente rien.
5. `ISC-4` et `ISC-12` sont `[scope:phase-2]` dans l'ISA : n'y touche pas. Pour tout ISC encore sous le seuil, consigne les scores exacts dans l'ISA (via ISATool), sans cocher.

## Preuves
Exécute `pytest` (`api/tests/segmentation`) et `ruff` ; vérifie qu'aucun fichier temporaire (`predictions.json`, caches) n'est suivi par git ; commite proprement sur la branche de build. Chiffres exacts, n par classe, intervalles de confiance. Ne coche rien sans mesure réelle sur le split test.

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Code produit uniquement dans `api/` et `scripts/` ; fichiers de travail seulement sous `MEMORY/WORK/`.
- Ne commite jamais d'audio ni de copie du corpus.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
