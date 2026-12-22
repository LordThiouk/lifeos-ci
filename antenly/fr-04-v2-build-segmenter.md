# Build ciblé — fr-04-segmentation : segmenter.py + classifieur + superposition

Dépôt : LordThiouk/antenly. Branche de travail : `isa/fr-04-v2-2026-12-21` (PR brouillon #100 vers main).
ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` (12 ISC, anti-critères A1 à A3, une feature F0, `phase: marking`, 4/12 cochées : ISC-1, 7, 8, 9).

Ton rôle : **build**. Objectif : livrer le moteur de segmentation qui manque, brancher ses prédictions dans les évaluateurs, mesurer honnêtement, et cocher uniquement ce qui est prouvé par une sortie brute.

## Contexte connu (à vérifier, pas à croire)

- Le build précédent a livré `api/src/antenly_api/segmentation/{schema,postfilter,overlap}.py`, `api/src/antenly_api/eval/{segmentation,boundaries,emission_type}.py`, `api/tests/segmentation/{test_schema,test_min_duration,test_other,test_eval}.py` et `scripts/check/fr04_threshold_state.py`.
- `verify-parallel` (run lifeos-ci 50932378768) a été bloqué au préflight (`code=4`) parce que 8 ISC restent ouvertes : ISC-2, 3, 4, 5, 6, 10, 11, 12.
- Le plan de Serena est écrit **dans l'ISA**, section `### Plan — FR-04 segmentation (Serena Blackwood / Architect, étape 3, verdict pass, 2026-12-21)`. S'il existe aussi un fichier `PLAN-SERENA*.md` dans le dossier de l'ISA ou ailleurs, lis-le.

## 1. Lecture obligatoire

1. `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` en entier (Test Strategy, Constraints, Decisions, plan Serena, Anti-criteria, Verification, Remaining Work), `fullrun-carry.json` et `COMPLETENESS.yml` du même dossier.
2. Le code existant : `api/src/antenly_api/segmentation/{schema,postfilter,overlap}.py`, `api/src/antenly_api/eval/{segmentation,boundaries,emission_type}.py`, les tests `api/tests/segmentation/`, `scripts/check/fr04_threshold_state.py`.
3. Les briques réutilisables de pré-annotation : `scripts/corpus/preannot/seg.py`, `parole.py`, `rep.py`, et les données du sceau `data/annotation/freeze-750/`, `data/annotation/review-750/`, `data/annotation/pubjingle-truth/`.

## 2. Construction (suivre strictement le plan Serena)

- **`api/src/antenly_api/segmentation/segmenter.py`** : segmenteur audio en 4 classes `parole`, `musique`, `pub`, `jingle` (résiduelles `silence` et `autre` hors dénominateur FR-04, jamais converties en musique). Selon le plan : décodage ffmpeg 16 kHz mono comme `preannot/seg.py` ; features 8 kHz / NFFT 512 / HOP 160 (50 fps) et garde parole numpy comme `preannot/parole.py` ; détecteur de répétitions `preannot/rep.py` pour pub/jingle.
- **Classifieur** : classification des segments en 4 classes, appelable depuis les évaluateurs, déterministe (graine fixée).
- **Superposition** : détecteur parole+musique (voix sur tapis musical, chant) dans `overlap.py`, drapeau `overlap_music_speech` booléen strict sur 100 % des segments, jamais `null` ; le chant n'est jamais `parole` sans drapeau.
- Passer les sorties par `postfilter.py` (absorption des segments < 1 s dans le voisin, jamais de suppression d'audio ; `autre` conservé).
- **Aucune dépendance externe nouvelle** : rester sur la pile existante `numpy` / `ffmpeg` / bibliothèque standard Python. Ne pas réintroduire `inaSpeechSegmenter`, tensorflow, ni aucun modèle téléchargé. Aucune modification de `api/pyproject.toml` ni de `uv.lock` pour ajouter un paquet.
- Split exigé par ISC-11 et ISC-12 : par fichier (jamais par segment), stratifié par station, graine `20261102` écrite ; aucun fichier du split test dans l'entraînement ni dans la calibration ; publier la liste des fichiers du split. Les 750 segments relus sont la seule vérité ; aucun label `model_only` du split test n'entre dans l'apprentissage ou le réglage (R1).

## 3. Branchement dans les évaluateurs

Brancher les prédictions du segmenteur/classifieur/détecteur de superposition dans :
- `eval/segmentation.py` : `--split=test` (ISC-2), `--per-class` (ISC-3), `--lang=wo` (ISC-4), `--overlap-flag` (ISC-10), `--per-class --per-station` (ISC-11), `--boundary-p95` (ISC-12) ; sortie JSON, IC Wilson 95 %, graine écrite, dénominateur 4 classes PRD, résiduelles publiées à part ;
- `eval/boundaries.py --tolerance=2s` (ISC-5) : F1 d'appariement 1-1 des frontières sur segments adjacents annotés, trous déclarés exclus ;
- `eval/emission_type.py` (ISC-6) : exactitude sur les segments `parole`.

But : que ISC-2, ISC-5, ISC-6, ISC-10, ISC-12 (et ISC-11 là où c'est mesurable) produisent de **vraies observations** et passent leurs tests et seuils si les données le permettent.

Audio réel : s'il n'est pas dans git, cherche comment les runs précédents l'obtiennent (dataset HF `LordThiouk/antenly-corpus`, liste `data/annotation/pubjingle-truth/hf-files.txt`, variable `HF_TOKEN` si fournie) et dépose-le **hors du dépôt**. Si l'audio est introuvable, dis-le exactement et mesure sur ce qui est disponible ; ne simule aucune mesure sur audio réel.

## 4. Tests

- Ajouter des tests unitaires et d'intégration solides sous `api/tests/segmentation/` (segmenter, classifieur, superposition, branchement des évaluateurs), avec fixtures WAV synthétiques générées par le code de test (l'audio réel n'est pas dans git).
- Lancer et capturer les sorties brutes exactes :
  - `uv run --project api pytest api/tests/segmentation/ -q`
  - `python3 scripts/check/fr04_threshold_state.py`
  - depuis `api/` si besoin : `uv run python -m antenly_api.eval.segmentation --split=test`, `--per-class`, `--lang=wo`, `--overlap-flag`, `--per-class --per-station`, `--boundary-p95`
  - `uv run python -m antenly_api.eval.boundaries --tolerance=2s`
  - `uv run python -m antenly_api.eval.emission_type`
- Noter pour chaque commande le code de sortie, les comptes pass/fail/skip et les métriques mesurées face au seuil.

## 5. Mise à jour de l'ISA

- Pour chaque ISC dont la preuve passe **avec sa sortie brute**, coche-la **uniquement** via l'outil ISA : `bun lifeos/LIFEOS/TOOLS/ISATool.ts tick MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md --isc ISC-N --evidence "<commande> -> <sortie brute> (date, HEAD)"` (cherche le chemin réel du clone lifeos si différent).
- **N'édite JAMAIS `ISA.md` à la main.** Ne change pas la phase, ne fige aucun seuil, ne réécris aucun critère.
- **Ne coche pas** ISC-4 (wolof : `langue` nulle sur 750/750) ni un critère de classe rare (ISC-3, ISC-11 sur jingle/pub) si les données ne permettent pas d'atteindre le seuil. Ne fabrique aucune étiquette, ne réduis pas l'échantillon pour rendre un seuil atteignable (R2). Publie les chiffres bruts honnêtes et laisse le critère ouvert.
- Ne coche jamais une ISC dont la mesure est sous son seuil.

## Interdits

- **Interdiction stricte de `git push` et de `git merge`** (ainsi que force-push, rebase sur main, gh/ssh/scp) : c'est `task.yml` qui committe et pousse proprement sur la branche courante. Ne pousse jamais sur main.
- Aucun code ni binaire concurrent dans le dépôt.
- N'affiche aucun secret, jeton, IP, e-mail ni URL de flux.

## Sortie attendue

Termine stdout par un résumé en français :
- VERDICT en une phrase ;
- fichiers créés/modifiés ;
- tableau ISC-1 à ISC-12 et A1 à A3 : cochée / ouverte, métrique mesurée vs seuil, commande ;
- sorties brutes des tests et évaluateurs ;
- ce qui reste bloqué par les données (ISC-4, classes rares) et pourquoi.

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}` si le moteur est livré, branché, testé et mesuré (même si certaines ISC restent ouvertes faute de données), sinon `{"status":"fail"}` ; puis le même résumé.
