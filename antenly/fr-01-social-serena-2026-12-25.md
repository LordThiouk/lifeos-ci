# Serena — plan de build de l'ISA enfant fr-01-live-social-streams (plan seulement, aucun code)

Dépôt antenly, branche `isa/fr-01-social-streams-2026-12-25` (PR #105, brouillon). ISA : `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`.
À lancer seulement après la signature de Vera. Sources de vérité : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA.

## Ta mission : Serena seule (plan / architecture)
1. Garde-fous, sinon arrêt en `fail` : dépôt propre ; `git diff --name-only 555765b91 HEAD` ne liste que `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`,
   `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/fullrun-carry.json`, `docs/isa-graph.md` et `docs/isa-graph.tsv` ; dans le carry, l'étape 2 (Vera) est `pass`.
2. Lis l'ISA, `scripts/ingest/worker_v2/`, `scripts/ingest/_common.py`, `tools/inventory/pool.py`, `tools/inventory/capture.py`,
   `api/src/antenly_api/ingest/`, `api/src/antenly_api/eval/coverage.py`, `api/src/antenly_api/licenses.py`, `api/tests/ingest/`,
   `docker-compose.yml`, `Dockerfile.ingest-v2`, `docs/PRD.md`, `CLEANROOM.md`.
3. Écris UN fichier : `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/PLAN-SERENA-2026-12-25.md`, 140 lignes au plus, en français simple :
   - Architecture : référence stable dans le pool ; résolveur dans un processus séparé, borné en temps ; URL média éphémère en mémoire
     seulement ; capture FFmpeg son seul ; détection du changement d'identifiant ; états ; couverture ; publication JetStream commune.
   - Comment tenir la bascule en 10 s, résolution comprise, sans capturer deux fois ni dépasser 60 résolutions par heure.
   - Briques open source, une ligne chacune : nom, rôle, licence. Cite une licence seulement si tu l'as lue ; sinon « licence à vérifier ».
     yt-dlp sans l'extra `default` (mutagen est sous GPL). Dis si un moteur JavaScript est requis pour YouTube et sous quelle licence.
     Choisis entre yt-dlp et streamlink par plateforme, avec la raison. Build FFmpeg LGPL : comment l'obtenir dans l'image.
   - Découpage en petites tâches par vague, tests rouges d'abord : chaque tâche = fichier réel, test de preuve (commande de l'ISA),
     dépendances, responsable (logique et tests : Forge ou Engineer ; interface : Aditi Sharma si besoin).
   - Preuve réelle (ISC-18, ISC-19) : où la lancer, durée, chiffres publiés, que faire si la plateforme refuse l'accès anonyme.
   - Section « Risques » et section « Décisions à prendre par Papa avant build » : D1 à D5, seuils à ratifier, une ligne par point, avec une
     recommandation et sa raison, sans trancher.
4. Commite ce seul fichier, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`, message
   `plan(fr-01-live-social-streams): plan Serena du 2026-12-25`.
5. Si le plan est réellement incohérent avec l'ISA, verdict `fail` et dis exactement ce qui manque.

## Interdits
- Serena ne code jamais.
- Ne coche et ne décoche rien (0/19 reste 0/19). `phase: marking` reste tel quel.
- Aucun fichier de code, de test, de migration, de workflow ni `docs/` modifié. Aucune édition de `ISA.md` : signale, ne fais pas.
- Ne tranche rien à la place de Papa (D1 à D5 et les seuils à ratifier). Aucun report en phase 2.
- N'invente aucune licence, aucune page de diffuseur, aucun chiffre. Clean-room : aucun code concurrent.
- Ne touche pas aux PR #100 et #103, à `models.txt`, `tools/annotation-clips`, `tools/engine-bench`, ni à l'ISA parente.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, cookie, adresse IP, URL de flux ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis le contrôle du point 1, un résumé de 15 lignes du plan
(architecture, briques et licences, vagues, risques, décisions) et `git diff --stat 555765b91`.
