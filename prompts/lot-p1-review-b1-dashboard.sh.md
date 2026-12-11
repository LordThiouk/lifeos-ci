# Revue lot P1 — B1 dashboard (PR #93)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p1-router-dashboard-20c4` (HEAD attendu `c902c6e` ou descendant).

## Périmètre STRICT — UN SEUL fichier

- `opencode/isa-pipeline-dashboard.sh`

Ignore tout le reste (router, pr-review-comment, tests, workflows).

## Mission

Revue **lecture seule** du render/upsert dashboard.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt.

## Points obligatoires

1. Marqueur `<!-- isa-pipeline-dashboard:v1:<slug> -->` ; render produit phase, table Feature×(Build/CR/Silas/Forge/Max)+liens, cases `[scope:human]`, prochaine action Papa.
2. Documente `wake_pipeline: true` (opt-in) ; n'absorbe **jamais** les revues complètes (pas de section Points bloquants type post-cell).
3. `upsert` délègue à `pr-review-comment.sh upsert-dashboard` ; conserve ARG_* avant render (pas de clobber --out).
4. Branche main/master refusée ; dépôt produit seul.
5. 0 LLM / 0 secret dans le script.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
