# Antenly fr-04 — Build sur le vrai audio (2026-12-22)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`.
Repars du code et de l'historique existants (ne réécris rien). Plan et Dispatch Map de Serena dans l'ISA : 0 écran, features `code` uniquement.

## Le vrai audio est monté
Les 170 fichiers `.opus` annotés de `review-750` sont téléchargés AVANT toi dans le dossier de la variable d'environnement `CORPUS_DIR` (mêmes chemins relatifs que le champ `file` du manifeste `data/annotation/review-750/manifest-review-750.json`). Aucun jeton n'est dans ton environnement : ne cherche pas à télécharger, n'affiche jamais de chemin de secret.
- Mappe-le vers ce qu'attend le code : `export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"` (ou le paramètre équivalent du code existant). Si `CORPUS_DIR` est vide ou absent, dis-le clairement dans les preuves et ne fabrique aucune mesure.
- Découpe par fichier, graine `20261102`, selon l'ISA : entraîne UNIQUEMENT sur le split train, zéro fuite train/test (aucun fichier des deux côtés). Calibration et réglages uniquement sur train.

## À faire (ISC ouvertes : ISC-2, ISC-3, ISC-6, ISC-10, ISC-11)
1. Entraîne le classifieur sur le train avec le vrai audio, puis **sauvegarde et recharge** l'artefact modèle (aller-retour vérifié) pour classer de l'audio neuf.
2. Mesure sur le split test, avec le vrai audio : **ISC-2** (exactitude globale), **ISC-3** (jingle), **ISC-6** (`emission_type` est renseigné sur les 750 segments), **ISC-10** (superposition), **ISC-11** (par classe ET par station).
3. Dès qu'une mesure passe son seuil : coche-la IMMÉDIATEMENT avec `bun LIFEOS/TOOLS/ISATool.ts tick --isc ISC-N --evidence "<chiffres exacts>"`, commite, puis passe à la suivante. Une mesure qui échoue reste ouverte, avec ses chiffres exacts consignés ; ne baisse aucun seuil.
4. `ISC-4` et `ISC-12` sont marqués `[scope:phase-2]` dans l'ISA : n'y touche pas.

## Preuves
Tests unitaires (`api/tests/segmentation`), `ruff`, puis les évaluations `eval.segmentation` sur le split test. Chiffres exacts, n par classe, intervalles de confiance. Ne coche rien sans mesure réelle.

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Code produit uniquement dans `api/` et `scripts/` ; fichiers de travail seulement sous `MEMORY/WORK/`.
- Ne commite jamais d'audio ni de copie du corpus.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
