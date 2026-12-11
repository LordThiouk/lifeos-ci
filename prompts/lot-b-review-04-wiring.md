# Revue mini #91 — wiring fullrun + stale

Cible PR #91 lifeos-ci — **uniquement** :
- `.github/workflows/fr-fullrun.yml` (partie build_parallel / permissions)
- `.github/workflows/list-stale-build-branches.yml`

Critères : only=build-parallel, permissions actions/PR, listing stale >7j sans delete. Verdict APPROVE ou REQUEST_CHANGES. `/tmp/task_done.md` 1re ligne JSON status.
