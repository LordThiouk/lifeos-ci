# Antenly maison — ligne acr-pics seule (Nix 2026-12-10 16:55 Dakar)

Dépôt antenly, branche `form/isc15-replay-speech-rule-2026-11-16` @ `1d1dfa9e`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**, phase build. La ligne **maison** est déjà mesurée — **ne relance pas** `maison-line-1615`. **Ne coche pas ISC-20.**

## Objectif (une seule ligne)
Publier les **6 mesures** de la ligne **acr-pics** uniquement (pas maison, pas simhash).
Découpage Nix : lignes séparées ; ce job = `acr-pics` seulement.
Si le temps risque de dépasser 28 min : publie d'abord les nombres déjà obtenus dans `/cleanroom/out/acr-pics.json` et `/tmp/task_done.md`, puis STOP (pas de relance).

### Montages (identiques à l'étape montage, lecture seule, hors dépôt)
1. Corpus gelé : 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis HF `LordThiouk/antenly-corpus` (`HF_TOKEN`). Hors dépôt (ex. `/tmp/antenly-frozen-corpus`).  
   `export ANTENLY_FROZEN_CORPUS=<chemin>` → `/cleanroom/frozen/corpus:ro`.
2. Référence : `export ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro`.

Puis :
- `docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check` (doit passer).
- Définis `CLEANROOM_REFERENCE_CMD_PICS` : chemin **relatif** à la racine de `extra/acr-senegal` d'un lanceur qui accepte  
  `./<cmd> --line pics --frozen <annotation> --corpus <corpus> --out <out>`  
  et écrit `/cleanroom/out/acr-pics.json` au contrat `{ligne,mesures}` avec les 6 champs.  
  Si aucun lanceur n'existe encore : crée-le **uniquement** dans le checkout `extra/acr-senegal` (jamais dans antenly). Réutilise l'empreinte pics du clone acr (`FP_BACKEND` défaut / pics), barème ISC-13/14/15 (bonne classe + faux positifs jingle/pub), même jeu gelé.
- Exécute :  
  `CLEANROOM_REFERENCE_CMD_PICS=<cmd> docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --run --line pics`
- Contrat `acr-pics.json` : `{"ligne":"acr-pics","mesures":{…}}` — chaque mesure = `{statut,valeur,detail}` avec `statut: mesure` et un **nombre réel** (jamais inventé, jamais zéro de complaisance). Les 6 clés : `rappel`, `faux_positifs`, `latence`, `taille_empreinte`, `robustesse_bruit`, `robustesse_mp3_64k`.
- N'assemble pas `--artifact` (simhash manque volontairement).
- Recopie les 6 nombres dans `/tmp/task_done.md`.

## Interdits
Pas de code/binaire acr dans antenly. Pas de coche ISC-20. Pas de verify. Pas de maison/simhash. Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main. Pas de relance du même job après timeout.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : montages ok/ko, chemin `acr-pics.json` hors dépôt, tableau des 6 valeurs mesurées (ou `non_mesure` + raison), ISC-20 `[ ]`.
