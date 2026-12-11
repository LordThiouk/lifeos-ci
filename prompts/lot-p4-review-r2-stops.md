# Revue lot P4 — R2 stops 124/137/limit + runbook + tests (PR #97)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p4-close-prep-stop-fe69` (PR #97 draft, HEAD ~`b857445`, base `main` post-#95).

## Périmètre STRICT

- `opencode/isa-pipeline-stop.sh`
- `opencode/isa-pipeline-router.sh` — `stop-timeout` / `stop-oom` / `stop-quota` / `stop-retry-cap`
- `opencode/isa-pipeline-advance.sh` — refus chaînage sur stops / timeout / oom / quota
- `.github/workflows/isa-pipeline.yml` — acceptation `stop-timeout`/`stop-oom` + map collect
- `docs/runbooks/isa-pipeline-stop-reprise.md`
- `opencode/isa-pipeline-timeout.sh` — PARTIAL vs hard 124 (lecture cohérence)
- `opencode/tests/isa-pipeline-stop-test.sh`
- `opencode/tests/isa-pipeline-router-test.sh` — cas stops
- `opencode/tests/isa-pipeline-advance-test.sh` — refus stop/timeout/oom

Ignore : close-prep déterministe / dash DONE (R1), sauf si impact stop.

## Mission

Revue **lecture seule**. Vérifie politique stop `124`/`137`/`limit reached` : **pas de relance aveugle**, checkpoint `PARTIAL` distinct du hard-stop, **zéro faux PASS**, runbook + tests.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).
- Ne pas relancer un run 124/137/limit tel quel.

## Points obligatoires

1. Classification : `124`/`TIMEOUT` → `stop-timeout` ; `137`/`OOM` → `stop-oom` ; `quota`/`limit` → `stop-quota` ; distincts (pas tout amalgamé en `stop-quota`).
2. Routeur / advance / collect : **aucun** chaînage auto sur `stop-*`, `timeout`, `oom`, `quota`, `done` ; `should-advance` refuse.
3. Soft-timeout P2 → `PARTIAL` (CI non rouge, `pass=false`, **0** ISC cochée sans preuve) **≠** hard 124 ; reprise PARTIAL ≤2 puis pause — ne pas traiter PARTIAL comme PASS.
4. Simulation : mark-cell TIMEOUT/OOM + last_stop → routeur émet le bon stop ; tests `isa-pipeline-stop-test` / router / advance couvrent.
5. Runbook `docs/runbooks/isa-pipeline-stop-reprise.md` : table stops, reprise humaine, interdits (pas de relance aveugle).
6. Tests : `bash opencode/tests/isa-pipeline-stop-test.sh` passe.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
