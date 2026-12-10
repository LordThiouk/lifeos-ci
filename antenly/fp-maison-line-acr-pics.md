# Antenly maison — sonde durée + 1 fichier rappel/FP acr-pics (Nix 2026-12-10 17:45 Dakar)

Dépôt antenly, branche `form/isc15-replay-speech-rule-2026-11-16` @ `7f796ec73d31`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**, phase build. **Ne relance pas** la ligne acr-pics complète (`maison-acr-pics-1655`). **Ne lance pas** la passe complète rappel/FP. **Ne coche pas ISC-20.** Ne lance pas acr-simhash ni maison.

Les « ~227 h » dans `pics-line.py` sont une estimation de calcul, **pas** une durée audio mesurée.

## Objectif (un seul job court)

### 1) Montages RO (identiques, hors dépôt antenly)
1. Corpus gelé : 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis HF `LordThiouk/antenly-corpus` (`HF_TOKEN`). Hors dépôt (ex. `/tmp/antenly-frozen-corpus`).  
   `export ANTENLY_FROZEN_CORPUS=<chemin>` → `/cleanroom/frozen/corpus:ro`.
2. Référence : `export ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro`.
3. `docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check` (doit passer).

### 2) Mesure ffprobe — durée réelle des 67 fichiers
Sur les 67 fichiers du corpus gelé (montés), mesure avec **ffprobe** la durée de chaque fichier et la **somme totale** (secondes et heures). Publie ces nombres mesurés dans `/tmp/task_done.md`. N'invente rien.

### 3) Chronomètre rappel + faux_positifs acr-pics sur **un seul** fichier
Dans `extra/acr-senegal` seulement (jamais dans antenly) : lanceur / script qui calcule **rappel** et **faux_positifs** pics sur **exactement 1 fichier** du gel, en chronométrant le temps mur réel.
- Si ce fichier **tient** sous le budget restant du job : estime combien de fichiers tiennent sous **25 min** (même rythme), puis lance **seulement le premier lot** de cette taille (rappel+FP sur ce lot). Publie les nombres mesurés du lot (pas de zéro inventé).
- Si **même un fichier dépasse** le budget : **ne lance aucun lot**. Donne le temps mesuré du fichier unique. Laisse rappel et faux_positifs en `non_mesure` / vides.
- N'écrase pas les 4 mesures déjà obtenues (latence, taille_empreinte, robustesse_*) avec des valeurs inventées ; si tu réécris `acr-pics.json`, conserve les mesures déjà `mesure` ou laisse-les inchangées hors dépôt.

### Interdits
Pas de code/binaire acr dans antenly. Pas de coche ISC-20. Pas de verify. Pas de simhash/maison. Pas de passe complète 67 fichiers. Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main. Pas de relance du même job après timeout.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis :
- somme durée audio ffprobe (s et h) des 67 fichiers
- temps mur rappel+FP pour 1 fichier
- lot lancé ? taille ? sinon raison + temps
- valeurs rappel/FP si mesurées, sinon `non_mesure`
- ISC-20 `[ ]`
