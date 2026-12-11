# Revue finale lot C — B1 workflows grille/sign (PR #89 @ cf536e7+)

Dépôt cloné : LordThiouk/lifeos-ci sur `cursor/lot-c-verify-parallel-a030`.
Revue **lecture seule** du diff `origin/main...HEAD` — **sous-revue B1**.

## Périmètre B1 (uniquement)
- `.github/workflows/fr-verify-parallel.yml`
- `.github/workflows/fr-sign-verify.yml`

N’ouvre pas `fr-fullrun.yml`, `fr-build-*.yml`, `_agent-run.yml` (B2).

## Interdit
- Aucune modification, commit, push, merge, PR.
- **Ne crée aucun** `REVIEW-*.md` sur la branche (pas de git commit/push).
- Aucun paramètre `model`. Aucun secret affiché. Pas de `sudo`.
- Diff fichier par fichier (`--stat` d’abord).

## Points obligatoires
1. Output `status=ok` + `head_sha` exposés pour le caller.
2. Matrice SHA figé ; rôles code-review / silas / forge-audit ; max-parallel 1..16.
3. `no_cache` + `reject_cache_hit` ; commentaires/récap PR **produit** seulement.
4. Retry BLOCK : `start_phase=build` + `feature` + `job_name` slugifié (pas de `+`).
5. Concurrency `fr-sign-verify` : groupe **par feature** (pas d’annulation multi-feature).
6. Aucun `-f model` dans la grille / retry.

## Rapport final (obligatoire)
Imprime dans le chat (et `/tmp/task_done.md` si le harness le lit) **sans commit** :

```
VERDICT: OK
```
ou
```
VERDICT: À CORRIGER
```

Puis bloquants (`fichier:ligne`) et mineurs. Une seule ligne `VERDICT:` en tête.
