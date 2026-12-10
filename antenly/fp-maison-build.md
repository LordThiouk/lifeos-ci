# Antenly maison — 12 valeurs artefact (Nix 2026-12-10 14:25 Dakar)

Dépôt antenly, branche `form/isc15-replay-speech-rule-2026-11-16` @ `02f76cf5073aca1c1dfc4922e3e8429954b17cad`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` cloné sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**, phase build. Étape 4 déjà signée (2.2). **Ne coche pas ISC-20.**

## Objectif
Publier les **12 valeurs** (3 lignes × 6 mesures) via le harnais clean-room, hors dépôt.

### Montages obligatoires (hôte → conteneur)
1. **Corpus audio gelé** — télécharger les 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis le dataset HF `LordThiouk/antenly-corpus` (`HF_TOKEN` fourni pour antenly). Déposer hors dépôt (ex. `/tmp/antenly-frozen-corpus`) en préservant l’arborescence attendue.  
   `export ANTENLY_FROZEN_CORPUS=<ce chemin>` → monté `/cleanroom/frozen/corpus:ro`.
2. **Référence** — `export ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro`.

Puis :
- `docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check` (doit passer).
- Exécuter **pics** et **simhash** en invocations séparées (`--run --line pics` puis `--run --line simhash`) avec `CLEANROOM_REFERENCE_CMD_PICS` / `_SIMHASH` pointant vers des commandes **dans** le checkout acr-senegal (jamais copiées dans antenly). Chaque ligne écrit son JSON neutre dans le volume `cleanroom_out`.
- Remplir la ligne **maison** avec l’outillage antenly déjà livré (`preannot.replay`, footprint, tests robustesse) → `maison.json` dans le même volume hors dépôt — **pas** dans git.
- Assembler : `--artifact` → `/cleanroom/out/artifact.json` + `.md` (volume nommé, hors dépôt).

## Si un montage est impossible
Écris **exactement** lequel (corpus / référence / commande de ligne / docker) et **pourquoi**. N’invente aucune valeur. `statut: non_mesure` + raison si une ligne manque.

## Interdits
Pas de code ni binaire acr dans antenly. Pas de coche ISC-20. Pas de verify. Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis : montages ok/ko, chemin artefact hors dépôt, tableau 3×6 (ou non_mesure + raisons), ISC-20 `[ ]`.
