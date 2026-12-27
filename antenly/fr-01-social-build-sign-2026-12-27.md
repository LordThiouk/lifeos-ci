# Forge — étape 4 (build) : contrôle du build déjà livré, ISA enfant fr-01-live-social-streams

Dépôt antenly, branche `isa/fr-01-social-streams-2026-12-25` (PR #105, brouillon), tête attendue `dd1ea7fef95e33dc6557b3b9e02960495d9137b7`.
ISA : `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`. Le code est déjà livré. Ta seule mission : le contrôler pour que le harnais signe l'étape 4.

## 1. Garde-fous (sinon verdict `fail`, sans rien modifier)
Tête égale à la tête attendue ; `git status --short` vide ; dans `fullrun-carry.json`, les étapes 1, 2 et 3 sont `pass` avec la même `scope_fp`.

## 2. Contrôle mécanique (sorties brutes dans le compte rendu)
- **Ne reste jamais plus de 60 s sans sortie** : le harnais coupe un agent silencieux. Les tests durent environ 17 min, lance-les donc en arrière-plan, dans `api/` :
  `nohup uv run pytest -v -rfs tests/ingest/test_social_*.py tests/ingest/test_ffmpeg_lgpl.py > /tmp/social.log 2>&1 &`
- Puis répète, un appel à la fois, avec une phrase d'avancement entre deux appels : `sleep 45; tail -n 3 /tmp/social.log`, jusqu'à la ligne finale `passed` ou `failed`.
- Ensuite `uv run ruff check .`.
- Un test qui ne peut pas tourner parce qu'un outil système est absent (ffmpeg, docker, gitleaks) est listé avec la raison ; tout autre échec donne `fail`.
- `Dockerfile.ingest-v2` : `asetpts` et le démultiplexeur `dash` sont bien dans les listes `--enable-*`.

## 3. Interdits stricts
- Aucun fichier modifié (code, test, ISA, docs, workflow). Aucune case cochée. `phase` et `progress` inchangés.
- Ne lance ni verify, ni max, ni sonde sur un direct réel. Pas de merge, pas de commit, pas de push (le harnais signe et pousse).
- N'écris pas `fullrun-carry.json`. Aucun secret, cookie, adresse IP, URL de flux ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis le contrôle du point 1, les sorties du point 2 et `git status --short`.
