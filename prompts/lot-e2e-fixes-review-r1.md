# Revue E2E fixes — R1 pause-human + dash (PR #98)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/isa-pipeline-e2e-fixes-7b01` (PR #98 draft, HEAD `fe6c723`, base `main` @ `de9b18c`).

## Périmètre STRICT (F1 + F2)

- `opencode/isa-pipeline-router.sh` — ordre : humains ouverts → `pause-human` **avant** `max-global`
- `.github/workflows/isa-pipeline.yml` — `run_global` seulement si `next_step == max-global` ; collect après `max-parallel` OK → redirect `pause-human` si human ouvert
- `opencode/isa-pipeline-dashboard.sh` — gabarit wake : `target_repo` **nom court** (`antenly`, pas `LordThiouk/antenly`)
- `opencode/tests/isa-pipeline-router-test.sh` — cas pause-human avant max-global + max-global sans human
- `opencode/tests/isa-pipeline-dashboard-test.sh` — assert nom court
- `opencode/tests/isa-pipeline-bricks-test.sh` — `run_global` conditionnel

Ignore : F3 brick-fullrun / wake `prompt_path` / `isa-human-tick` pipeline_prompt (R2).

## Mission

Revue **lecture seule**. Vérifie que Max global n’est jamais lancé tant qu’une ISC `[scope:human]` est ouverte, et que le dash propose un `target_repo` compatible choice workflow.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).

## Points obligatoires

1. Router : après `need_max` vide, si `humans` non vide → `pause-human` **avant** le bloc `max-global` ; raison claire ; `llm=false`.
2. Workflow : `isa-max.run_global` = expression `next_step == 'max-global'` (pas `true` literal sur `max-parallel`).
3. Collect : après `max-parallel` + brick ok, check `human-tick-pr.sh candidates` sur ISA produit → `succ=pause-human` si human ; sinon successor nominal `max-global`.
4. Dash render : block wake affiche `target_repo: <short>` via `${ARG_REPO##*/}` ; jamais `OWNER/NAME` dans ce bloc.
5. Tests : router « pause avant max-global » + « max-global sans human » ; dashboard refuse `LordThiouk/antenly` ; bricks assert `max-global` dans `run_global`.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
