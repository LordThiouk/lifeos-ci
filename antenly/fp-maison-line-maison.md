# Antenly maison — ligne maison seule (Nix 2026-12-10 16:15 Dakar)

Dépôt antenly, branche `form/isc15-replay-speech-rule-2026-11-16`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**, phase build. Étape 4 déjà signée (2.2). **Ne coche pas ISC-20.**

## Objectif (une seule ligne)
Publier les **6 mesures** de la ligne **maison** uniquement (pas pics, pas simhash).
Découpage Nix : 3 jobs séparés — ce job = `maison` seulement.

### Montages (mêmes que l'étape montage, lecture seule, hors dépôt)
1. Corpus gelé : 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis HF `LordThiouk/antenly-corpus` (`HF_TOKEN`). Hors dépôt (ex. `/tmp/antenly-frozen-corpus`).  
   `export ANTENLY_FROZEN_CORPUS=<chemin>` → `/cleanroom/frozen/corpus:ro`.
2. Référence : `export ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro` (monté pour `--check` ; **ne lance pas** `--run --line pics|simhash`).

Puis :
- `docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check` (doit passer).
- Mesure la ligne maison avec l'outillage antenly déjà livré, sur le jeu gelé :
  - rappel + faux_positifs : `python -m preannot.replay --build` puis `--replay` (barème ISC-13/14/15)
  - latence : `python -m preannot.replay --speed` (ISC-5)
  - taille_empreinte : octets/heure (+ octets/contenu en `detail`) depuis `out/fp2`
  - robustesse_bruit + robustesse_mp3_64k : conditions ISC-2 (`pytest … -k mp3_bruit` / taux mesuré)
- Écris `/cleanroom/out/maison.json` (volume `cleanroom_out`, hors dépôt) au contrat :
  `{"ligne":"maison","mesures":{…}}` — chaque mesure = `{statut,valeur,detail}` avec `statut: mesure` et un **nombre réel** (jamais inventé, jamais zéro de complaisance).
- N'assemble pas `--artifact` complet (les lignes acr manquent volontairement).
- Recopie les 6 nombres dans `/tmp/task_done.md`.

## Interdits
Pas de code/binaire acr dans antenly. Pas de coche ISC-20. Pas de verify. Pas de pics/simhash. Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : montages ok/ko, chemin `maison.json` hors dépôt, tableau des 6 valeurs mesurées (ou `non_mesure` + raison), ISC-20 `[ ]`.
