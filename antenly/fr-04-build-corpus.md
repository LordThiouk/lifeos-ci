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
3. Si un seuil n'est pas atteint au premier passage : itère sur les features audio et les hyperparamètres UNIQUEMENT sur le train (validation croisée interne par fichier), puis ré-évalue UNE fois sur le test. Ne règle jamais rien en regardant le test ; ne baisse aucun seuil.
4. Coche via `bun LIFEOS/TOOLS/ISATool.ts tick --isc ISC-N --evidence "<chiffres exacts, n, IC>"` UNIQUEMENT les ISC dont le seuil est prouvé sur le test, puis commite. Un seuil qui échoue reste ouvert, chiffres exacts consignés ; n'invente rien.
5. `ISC-4` et `ISC-12` sont `[scope:phase-2]` dans l'ISA : n'y touche pas.

## Preuves
Exécute `pytest` (`api/tests/segmentation`) et `ruff` ; vérifie qu'aucun fichier temporaire (`predictions.json`, caches) n'est suivi par git ; commite proprement sur la branche de build. Chiffres exacts, n par classe, intervalles de confiance. Ne coche rien sans mesure réelle sur le split test.

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Code produit uniquement dans `api/` et `scripts/` ; fichiers de travail seulement sous `MEMORY/WORK/`.
- Ne commite jamais d'audio ni de copie du corpus.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
