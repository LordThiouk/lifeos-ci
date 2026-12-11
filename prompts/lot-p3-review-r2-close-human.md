# Revue lot P3 — R2 human-tick / close-prep / dash / timeouts (PR #95)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p3-assembler-bricks-60b1` (PR #95 brouillon, HEAD ~`90d73ea`, base `main` post-#94).

## Périmètre STRICT

- `.github/workflows/isa-pipeline.yml` — jobs `isa-human-tick`, `isa-close-prep` (+ collect/advance si liés)
- `opencode/isa-pipeline-close-prep.sh`
- `opencode/isa-pipeline-dashboard.sh` (lecture ; liens wake)
- `.github/workflows/isa-human-tick.yml` — `wake_pipeline` opt-in (déjà P2)
- `opencode/isa-pipeline-timeout.sh` + `opencode/tests/isa-pipeline-timeout-test.sh` (wrapper P2)
- `opencode/tests/isa-pipeline-close-prep-test.sh`
- `opencode/tests/isa-pipeline-dashboard-test.sh` / `isa-pipeline-wake-test.sh` (cohérence)

Ignore : branchement `isa-build`/`isa-verify`/`isa-max` (R1).

## Mission

Revue **lecture seule**. Vérifie pause humaine wake opt-in, close-prep 0 LLM, dash, PARTIAL/reprises et wrapper timeout.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).
- **Interdit** d’appeler / brancher `fr-close-max` LLM pour close-prep.

## Points obligatoires

1. `isa-human-tick` (pause-human) : **pas** d’appel `isa-human-tick.yml` sans `isc_ids` ; dash upsert avec rappel **`wake_pipeline=true`** ; défaut workflow human-tick = **`false`** (opt-in).
2. `isa-close-prep` : bash pur (`isa-pipeline-close-prep.sh`) ; refuse si ISC ouvertes / human ouverts / `max_global≠PASS` ; marque `close_prep=DONE` ; **0** appel opencode / **0** `fr-close-max` ; jamais merge / push main.
3. Tableau de bord : upsert marqueur unique ; **liens** seuls ; n’absorbe pas les revues (P5 hors périmètre) ; wake documenté.
4. Wrapper P2 timeouts : early-exit ; idle **4 min** ; soft **23**/28 → DONE|PARTIAL ; reprise PARTIAL max **2**/cellule ; PARTIAL → `pass=false` / `isc_checked=false`.
5. Pipeline : re-dispatch PARTIAL = même étape ; stops 124/quota sans wake aveugle (cohérent P2).
6. Tests : `bash opencode/tests/isa-pipeline-close-prep-test.sh` et `bash opencode/tests/isa-pipeline-timeout-test.sh` passent.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
