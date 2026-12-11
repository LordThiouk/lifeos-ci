# Revue lot P1 — dashboard upsert (PR #93)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p1-router-dashboard-20c4` (PR #93 brouillon).

## Périmètre STRICT (1–2 fichiers principaux)

- `opencode/isa-pipeline-dashboard.sh`
- `opencode/pr-review-comment.sh` (uniquement la commande `upsert-dashboard` + helpers associés)

Tu peux lire `opencode/tests/isa-pipeline-dashboard-test.sh` pour vérifier la couverture, sans élargir le verdict hors upsert/render.

## Mission

Revue **lecture seule** du tableau de bord unique (upsert idempotent).

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt.

## Points obligatoires

1. Un seul commentaire PR produit identifié par marqueur `<!-- isa-pipeline-dashboard:v1:<slug> -->` ; find → PATCH, sinon POST.
2. Corps = phase, table Feature×(Build/CR/Silas/Forge/Max) + **liens**, cases `[scope:human]`, prochaine action Papa.
3. Documente `wake_pipeline: true` dans le dash (opt-in) ; n'absorbe **jamais** les revues complètes (pas de section Points bloquants type post-cell).
4. Refuse `extra_repos` (dépôt produit seul). Truncate réutilisé.
5. Tests : create puis update → toujours 1 commentaire ; dry-run ; mock gh via `PR_REVIEW_GH`.
6. Aucun secret dans argv ; corps via stdin/`body=@-`.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
