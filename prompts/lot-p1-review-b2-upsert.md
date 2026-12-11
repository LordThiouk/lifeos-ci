# Revue lot P1 — B2 upsert-dashboard (PR #93)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p1-router-dashboard-20c4` (HEAD attendu `c902c6e` ou descendant).

## Périmètre STRICT — UN SEUL fichier

- `opencode/pr-review-comment.sh`

Concentre-toi **uniquement** sur `upsert-dashboard` et ses helpers (`find_comment_id_by_marker`, `patch_issue_comment`, `gh_bin` / `PR_REVIEW_GH`). Ignore `post-cell` / `post-recap` sauf régression évidente.

## Mission

Revue **lecture seule** de l'upsert idempotent du commentaire dashboard.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt.

## Points obligatoires

1. Find commentaire par marqueur exact → PATCH ; sinon POST. Un seul commentaire vivant.
2. Refuse `extra_repos` (virgule dans --repo). Marqueur doit être présent dans body-file.
3. Truncate réutilisé ; corps via `body=@-` (stdin), pas de secret en argv.
4. `PR_REVIEW_GH` surcharge testable ; dry-run : `action=created|updated` + dry_run=true.
5. Pagination comments ≤20 pages ; jq pour le filtre marqueur.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
