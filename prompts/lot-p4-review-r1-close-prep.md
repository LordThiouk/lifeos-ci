# Revue lot P4 — R1 close-prep déterministe (PR #97)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p4-close-prep-stop-fe69` (PR #97 draft, HEAD ~`b857445`, base `main` post-#95).

## Périmètre STRICT

- `opencode/isa-pipeline-close-prep.sh`
- `.github/workflows/isa-pipeline.yml` — job `isa-close-prep` (+ collect/advance liés à `done` / close-prep)
- `opencode/isa-pipeline-router.sh` — transition `close_prep=DONE` → `next_step=done` uniquement
- `opencode/isa-pipeline-dashboard.sh` — upsert dash `DONE` / cohérence marqueur (lecture)
- `opencode/tests/isa-pipeline-close-prep-test.sh`
- `opencode/tests/isa-pipeline-router-test.sh` — cas `done` / close-prep seulement

Ignore : politique stop 124/137/limit, runbook stop, `isa-pipeline-stop.sh` (R2).

## Mission

Revue **lecture seule**. Vérifie que `close-prep` est **100 % déterministe, sans LLM** : zéro appel modèle / opencode / `fr-close-max`, préconditions complètes, dash cohérent, `done` no-op.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).
- **Interdit** d’appeler / brancher `fr-close-max` LLM.

## Points obligatoires

1. `isa-pipeline-close-prep.sh` : bash pur ; commandes `check`/`run` ; refuse si ISC ouvertes / `[scope:human]` ouverts / `max_global≠PASS` ; `already-done` si `close_prep=DONE` ; marque `close_prep=DONE` + `next_step=done` ; **0** opencode / **0** `fr-close-max` ; refuse `main`/`master` ; jamais merge.
2. Job `isa-close-prep` dans `isa-pipeline.yml` : **pas** de `uses:` vers `fr-close-max` ; appelle le script bash ; sortie `status=ok|already-done`.
3. Routeur : `close_prep=DONE` → `next_step=done` (pas `pause-human`) ; `llm=false` ; close-prep seulement si ISA 100 % + Max global PASS + 0 human.
4. Dash : upsert marqueur unique ; `next_step=done` / raison close-prep ; **liens** seuls (n’absorbe pas les revues).
5. Advance / collect : `done` et `already-done` → **pas** de re-dispatch ; jamais `-f model`.
6. Tests : `bash opencode/tests/isa-pipeline-close-prep-test.sh` passe ; cas router `done` OK.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
