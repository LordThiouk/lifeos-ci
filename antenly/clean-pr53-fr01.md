# Nettoyage avant merge — isa/fr-01-vera-2026-11-26

Tu travailles sur LordThiouk/antenly, branche `isa/fr-01-vera-2026-11-26` (déjà checkout, historique complet disponible, `origin/main` présent).
Règle de Papa : supprimer TOUS les fichiers de travail et ne garder que les fichiers produit + l'ISA `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

## Interdits
- Ne modifie, ne supprime ni ne reformate JAMAIS `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` (ni à la main, ni par outil).
- N'écris jamais sur main, ne réécris pas l'historique (pas de rebase, pas de reset, pas de force), pas de push, pas de merge de PR (le workflow pousse).
- Ne supprime AUCUN autre fichier que ceux listés à l'étape 2. Ne touche pas aux fichiers produit (api/, scripts/, data/, tools/, docs/, migrations/, tests, fixtures).

## Étape 1 — Mise à jour depuis main
Essaie `git merge origin/main` (message par défaut). Si les conflits sont triviaux, résous-les en gardant les changements produit de la branche et en intégrant ceux de main sans rien perdre ; ne résous JAMAIS un conflit sur l'ISA en l'éditant à la main : en cas de conflit sur l'ISA, annule (`git merge --abort`) et signale-le.
Si la commande `git merge` est refusée par la politique de l'environnement, NE LA CONTOURNE PAS (pas de pull, rebase, cherry-pick ni autre détour) : note « merge refusé » et passe à l'étape 2.
Conflits connus avec main sur : data/inventory/PRD-GAP.md, data/inventory/REPORT.md, data/inventory/channels.csv, data/inventory/streams.csv (la branche contient les mesures plus récentes du run d'ingestion ; main contient les mesures du run de la PR #48 mergée). Si tu fusionnes, garde la version de la branche pour ces 4 fichiers de données et mentionne-le dans task_done.

## Étape 2 — Suppression des fichiers de travail (git rm, liste exhaustive)
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-defer-isc6-8.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-f6-cr-block-fix.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-f6-forge-classify-fix.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-f6-rawgate-plus1.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-f6-source-probe-audit-gaps.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-ingest-v2-build.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-isc-gaps-worker-imputation.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-isc-papa-2026-12-17.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-isc20-window-tool.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-reanchor-isc21-22.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-reanchor-stale-f6.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-tick-isc21-probes-dec14.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-untick-isc3.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-worker-v2-soak-fixes.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-worker-v2-watchdog-url-failover.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT-worker-v2-watchdog-url-log-rotate.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/PROMPT.md`
- `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/fullrun-carry.json`
- `prompts/fr01-dec.md`

Commande : `git rm -- <chaque fichier ci-dessus>` puis vérifie avec `git ls-files` qu'aucun n'existe plus, et que `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` est toujours présent et inchangé (`git diff --stat HEAD~1 -- MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` doit être vide pour ton commit).

## Étape 3 — Tests
Depuis la racine du dépôt, dans api/ : `uv run pytest tests/ingest -q` (ou `python -m pytest tests/ingest -q` si uv est absent), puis si possible `python -m pytest tools/inventory/tests -q` depuis la racine. Tests ciblés sur ce que la PR touche.
Tu dois rapporter honnêtement le résultat réel (commande, nombre de tests passés/échoués). Si l'outil est absent ou les tests ne peuvent pas tourner, dis-le tel quel : ne prétends jamais qu'ils passent.

## Étape 4 — Commit
Un commit unique, message : `chore: retire les fichiers de travail (PROMPT/carry/etc.) avant merge`. Pas de push (le workflow s'en charge).

## Fin
Écris /tmp/task_done.md, 1re ligne {"status":"pass"} ou {"status":"fail"}, puis : SHA du commit, liste exacte des fichiers supprimés (git show --stat --name-status HEAD), état du merge de main (fait / refusé par la politique / conflits restants avec fichiers), résultat réel des tests.
