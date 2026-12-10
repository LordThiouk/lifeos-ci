# Antenly maison — chronomètre rappel/FP acr-pics 1 fichier (Nix 2026-12-10 19:20 Dakar)

Branche `cursor/maison-pics-1file-1920-618d` @ `7f796ec73d31` (ne pousse PAS sur form/isc15… ni ffprobe/simhash).
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**, phase build. **Ne relance pas** maison-pics-probe-1745 ni maison-acr-pics-1655. **Ne coche pas ISC-20.** Pas de ffprobe 67 (déjà mesuré : 227,129841 h). Pas de simhash. Pas de verify. Pas d'agent qui cherche : exécute le script/lanceur, rien d'autre.

## Montages RO
1. Corpus gelé : 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis HF `LordThiouk/antenly-corpus` (`HF_TOKEN`). Hors dépôt. `export ANTENLY_FROZEN_CORPUS=<chemin>` → `/cleanroom/frozen/corpus:ro`.
2. `export ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro`.
3. `docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check`.

## Travail (script only)
1. Choisis **exactement 1 fichier** du gel (premier de `hf-files.txt` sauf consigne contraire écrite).
2. Chronomètre le **temps mur** du calcul **rappel** + **faux_positifs** acr-pics sur ce seul fichier (dans `extra/acr-senegal` seulement).
3. Publie : temps de calcul (s), durée audio de ce fichier (ffprobe sur ce fichier seul, s), rappel et faux_positifs s'ils sortent ; sinon `non_mesure`.
4. Estime combien de fichiers tiennent sous **25 min** au même rythme.
   - Si N≥2 : lance **seulement le premier lot** de taille min(N, fichiers restants) pour rappel+FP ; publie les mesures du lot.
   - Sinon : **ne lance aucun lot**.
5. N'invente aucune valeur. Pas de code/binaire acr dans antenly.

## Interdits
Pas ISC-20. Pas verify. Pas #41/#50. Pas merge/main/force-push/model=/task.yml ISA/carry à la main/SHA recollé.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : temps mur 1 fichier ; durée audio 1 fichier ; lot ? ; rappel/FP ou non_mesure ; ISC-20 [ ].
