# Revue mini #91 — feature-overlap + plan

Cible (branche `cursor/lot-b-build-parallel-6af7`, PR #91 lifeos-ci) — **uniquement** :
- `opencode/feature-overlap.sh`
- `opencode/build-parallel-plan.sh`

Critères : vagues d'overlap correctes, pas de delete, timeout 28 implicite dans le plan, branches `build/<isa>/<feature>-<run_id>`, aucun secret, pas de force-push. Verdict final : APPROVE ou REQUEST_CHANGES + 3–8 bullets. Écris `/tmp/task_done.md` 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`.
