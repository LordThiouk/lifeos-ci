# Revue mini #91 — workflows build-parallel

Cible PR #91 lifeos-ci — **uniquement** :
- `.github/workflows/fr-build-parallel.yml`
- `.github/workflows/fr-build-feature.yml`

Critères : max-parallel≤3, timeout 28, nesting ≤4 (_agent-run), skip_sign_carry/skip_pr, actor LordThiouk, pas de param model forcé. Verdict APPROVE ou REQUEST_CHANGES. `/tmp/task_done.md` 1re ligne JSON status.
