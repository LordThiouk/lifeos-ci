# Antenly fr-04 — Expériences en validation croisée, entraînement seul (2026-12-23)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21` (PR #100). ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`. Aucun écran : tout est `code`.
**But : dire quels leviers marchent, chiffres à l'appui. Ce run ne coche aucun ISC et ne modifie pas le code de production (`api/src`).**

## Interdits (un seul écart annule le run)
- **Ne lis, ne prédis et n'évalue JAMAIS les 36 fichiers test.** Seuls les 134 fichiers train de `review-750` (split `file_split`, graine 20261102) et `data/annotation/fr04-lots/train-extra/manifest-train-extra.json` sont utilisables. Pose une assertion au début du script.
- **Aucune feature tirée d'un label humain** (`class`, `emission_type`, `overlap_music_speech`) d'un autre segment, même voisin. Aucune feature tirée du manifeste d'échantillonnage (nombre de segments relus du fichier, rang, écart au segment relu voisin) : absente en production. La branche `build/ISA/F0-51223118815` contient cette fuite : ne la reprends pas.
- N'utilise pas `fr04-lots/a-trancher` (labels en attente) ni `reserve-banc.json`.

## Audio
Les 170 `.opus` sont dans `CORPUS_DIR`. S'il est vide, dis-le et arrête. Télécharger du code ou des poids publics est permis ; n'affiche aucun secret.

## Protocole
Un script `scripts/corpus/cv_fr04.py`. 5 plis groupés par fichier, figés, identiques pour toutes les variantes. Un segment de `train-extra` suit le pli de son fichier et ne sert qu'à l'entraînement : **le score porte toujours sur les mêmes segments de `review-750` train**, pour rester comparable. Réglages choisis par CV interne au pli.
Extrais chaque jeu de features UNE fois, en parallèle (`nproc`), cache sous `/tmp`.

Variantes classe (ISC-2, 3, 11), cumulées dans cet ordre :
- A. existant : 90 features + station, softmax.
- B. A + `train-extra`.
- C. B + normalisation de niveau PAR FICHIER, avant toute feature : RMS vers -20 dBFS, puis EBU R128 (`ffmpeg loudnorm` ou mesure `ebur128`). Publie d'abord le niveau médian par station : un audit annonce 20,3 dB d'écart, confirme ou corrige.
- D. embeddings EfficientAT `mn10_as` (dépôt `fschmid56/EfficientAT`, licence MIT, poids dans ses releases GitHub ; PyTorch CPU suffit, aucun export ONNX n'est publié ; entrée 32 kHz mono ; vérifie dans le code). Moyenne + écart-type sur le segment, puis régression logistique régularisée. Teste D seul et D + C.
- E. meilleure variante + répétition : pour le segment, cluster recouvrant de `data/corpus/preannotation/full-v1/clusters.json` (classe du cluster, nombre d'occurrences, durée médiane, part de parole). Ces champs sont automatiques, sans label humain.

Variantes type d'émission (ISC-6, segments `parole`) :
- F0. règle « type majoritaire de la station » (référence, environ 53 %) ; F1. existant ; F2. embeddings D ; F3. F2 + contexte du fichier : moyenne des probabilités prédites sur des fenêtres régulières de TOUT le fichier audio (jamais les seuls segments relus) + timeline `ina`.

## Sortie
`MEMORY/WORK/2026-11-02-fr-04-segmentation/cv-train-2026-12-23.md` : un tableau par variante avec exactitude, rappel par classe (k/n et IC Wilson 95 %), erreur par station, écart apparié à la variante précédente, temps CPU par heure d'audio. Donne aussi le rappel pub et jingle hors contenus répétés entre plis (même `cluster_id`). Conclus en 5 lignes : quoi garder, quoi abandonner. Un résultat négatif est un résultat. Rien d'inventé : une variante non lancée est notée « non mesurée ».

## Temps : 45 min
Une commande muette 360 s te fait couper : tout calcul long en `nohup ... > /tmp/x.log 2>&1 &`, une ligne de progression au moins toutes les 60 s, lecture du log par commandes de moins de 90 s. Commite le script dès qu'il tourne, puis le rapport après CHAQUE variante. À 30 min, plus de nouvelle variante : priorité A, B, D, E, F2, puis C et F3.

## Fin
`ruff` propre sur le script, `pytest api/tests/segmentation` vert, `git status --porcelain` propre (aucun audio, poids, cache ou prédiction suivi). S'il reste du temps, rejoue et ré-ancre via `ISATool tick --evidence` les ISC déjà cochés dont la preuve est périmée ; ne ré-ancre que ce que tu as vraiment rejoué.
Règles : `ISA.md` uniquement via `bun LIFEOS/TOOLS/ISATool.ts` ; pas de merge, pas de push sur main, pas de force-push ; ne touche pas `.fullrun`. Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
