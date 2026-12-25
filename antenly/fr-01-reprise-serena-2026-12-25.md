# Serena — plan de correction de fr-01 (Papa, 2026-12-25)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`. À lancer après la signature de Vera.

## Ta mission : Serena seule (architecture, aucun code)
1. Lis l'ISA (constats du 2026-12-25), `scripts/ingest/worker_v2/`, `scripts/ingest/cost_report.py`, `scripts/ingest/_common.py`,
   `tools/inventory/pool.py` (RegionFailover, LocalFailureIsolator), `tools/inventory/capture.py`, `tools/inventory/probe.py`,
   `api/src/antenly_api/ingest/`, `api/src/antenly_api/eval/coverage.py`, `Dockerfile.ingest-v2`, les deux fichiers compose et `docs/PRD.md`.
2. Écris le plan dans l'ISA, sans fichier à part : `ISATool.ts append <ISA> --section "Remaining Work" --file /tmp/plan.txt`. Commence par
   `### Plan de correction (Serena, 2026-12-25)`, 60 lignes au plus, **aucune case à cocher**. Contenu : points de branchement exacts (fichier et
   ligne), contrats de données, tests d'intégration sur le worker réel, risques. Trois lots :
   A) états réels, silence, type de média, sous-flux ; B) cadence, octets par cadence, JetStream, bascule par région ; C) FFmpeg LGPL, tests uptime, relecture.
3. Points à trancher dans le plan : une seule ligne d'état par fenêtre et par chaîne ; pas de double capture quand un serveur revient ; aucune URL
   signée ni secret dans les messages ; que faire si la file est injoignable (la capture continue, tampon borné, perte comptée et visible).
4. Commite la seule ISA, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`, message `plan(fr-01): plan de correction Serena du 2026-12-25`.

## Interdits
Serena ne code jamais. Aucun autre fichier. Aucun intitulé d'ISC modifié, aucune coche, `phase:` inchangée. N'écris pas `fullrun-carry.json`.
Pas de push, de merge ni d'autre workflow. Aucun secret, IP, e-mail ni URL de flux.

## /tmp/task_done.md
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis un résumé de 15 lignes.
