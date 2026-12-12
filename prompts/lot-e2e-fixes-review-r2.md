# Revue E2E fixes — R2 prompt_path + wake (PR #98)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/isa-pipeline-e2e-fixes-7b01` (PR #98 draft, HEAD `fe6c723`, base `main` @ `de9b18c`).

## Périmètre STRICT (F3 + wake)

- `.github/workflows/isa-pipeline.yml` — garde route : refuse `prompts:…/brick-fullrun.md` si `isa_path` ∈ `MEMORY/*`
- `opencode/isa-pipeline-wake.sh` — exige `--prompt-path` (≠ brick-fullrun) pour ISA `MEMORY/…` ; support `--next-step` ; transmission au dispatch
- `.github/workflows/isa-human-tick.yml` — inputs `pipeline_prompt_path` / `pipeline_next_step` ; step wake les passe
- `opencode/tests/isa-pipeline-wake-test.sh`
- `opencode/tests/isa-pipeline-prompt-guard-test.sh`
- `opencode/tests/run-all.sh` — enregistrement du test prompt-guard

Ignore : F1 pause-human / F2 dash short name (R1).

## Mission

Revue **lecture seule**. Vérifie que le défaut `brick-fullrun.md` ne peut plus détourner Vera sur une ISA produit, et que le wake human-tick peut transmettre un `prompt_path` (et `next_step`) sûrs.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt.

## Points obligatoires

1. Route `isa-pipeline.yml` : si prompt = brick-fullrun (défaut ou explicite) **et** `isa_path` commence par `MEMORY/` → `fail` exit 64 avec message clair.
2. Wake `dispatch` : pour `MEMORY/*`, refuse prompt vide / brick-fullrun ; accepte `target:…/PROMPT.md` ; passe `-f prompt_path=` et optionnellement `-f next_step=` ; **jamais** `-f model`.
3. `isa-human-tick.yml` : inputs `pipeline_prompt_path` + `pipeline_next_step` sur `workflow_dispatch` **et** `workflow_call` ; step Wake les forward à `isa-pipeline-wake.sh`.
4. Tests : wake refuse MEMORY sans prompt ; wake dry/dispatch avec prompt+next_step OK ; prompt-guard-test présent dans `run-all.sh` ; bricks mentionne la garde YAML.
5. Cohérence : un wake post-tick **sans** `pipeline_prompt_path` sur ISA MEMORY doit échouer tôt (wake ou route), pas relancer Vera avec brick-fullrun.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
