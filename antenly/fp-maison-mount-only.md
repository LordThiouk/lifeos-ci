# Antenly maison — étape 1 montages seuls (Nix 2026-12-10 15:20 Dakar)

Dépôt antenly, branche `form/isc15-replay-speech-rule-2026-11-16` @ `7147ba2718a86ad793569c44cbd308440b0c5910`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**, phase build. **Étape 1 seulement** (Nix) : prouver les deux montages. **Ne calcule pas les 12 valeurs. Ne lance pas `--artifact`.**

## Montages à établir (hôte → conteneur)
1. **Corpus gelé** — télécharger les 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis HF `LordThiouk/antenly-corpus` (`HF_TOKEN` fourni). Déposer **hors dépôt** (ex. `/tmp/antenly-frozen-corpus`) en préservant l’arborescence.  
   `export ANTENLY_FROZEN_CORPUS=<chemin>` → `/cleanroom/frozen/corpus:ro`.
2. **Référence** — `export ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro`.

Puis uniquement :
```bash
docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check
```
(ou commande équivalente du README cleanroom).

## Rapport obligatoire dans `/tmp/task_done.md`
1re ligne : `{"status":"pass"}` si **les deux** montages sont visibles et `--check` vert ; sinon `{"status":"fail"}`.
Puis, factuel :
- corpus : chemin hôte, nb fichiers vus, visible dans le conteneur oui/non + preuve (`ls` / sortie `--check`) ;
- référence : chemin hôte (`extra/acr-senegal`), visible oui/non + preuve ;
- si un montage est impossible : **lequel** et **pourquoi** (sans inventer de valeur).

## Interdits
Pas de calcul des 12 mesures. Pas de `--artifact`. Pas de code/binaire acr dans antenly. **Ne coche pas ISC-20.** Pas de verify. Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.
