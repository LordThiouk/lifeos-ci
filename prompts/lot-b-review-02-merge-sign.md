# Revue mini #91 — merge-back + sign post-merge

Cible PR #91 lifeos-ci — **uniquement** :
- `opencode/build-merge-back.sh`
- `opencode/build-sign-post-merge.sh`

Critères : conflit → exit 10 + commentaire PR, jamais `--force` ; signature uniquement après merge-back sur SHA final PR ; plan ISC-par-ISC documenté. Verdict APPROVE ou REQUEST_CHANGES. `/tmp/task_done.md` 1re ligne JSON status.
