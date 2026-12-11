# Revue lot P3 — R1 briques build/verify/max (PR #95)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p3-assembler-bricks-60b1` (PR #95 brouillon, HEAD ~`90d73ea`, base `main` post-#94).

## Périmètre STRICT

- `.github/workflows/isa-pipeline.yml` — jobs `isa-build`, `isa-verify`, `isa-max` (+ `isa-vera`/`isa-serena` si nécessaires pour le branchement)
- Références lecture seule (ne pas modifier) : `fr-build-parallel.yml`, `fr-verify-parallel.yml`, `fr-max-parallel.yml`
- `opencode/isa-pipeline-advance.sh` (successeur + dispatch `next_step`)
- `opencode/tests/isa-pipeline-bricks-test.sh`
- `opencode/tests/isa-pipeline-advance-test.sh` (carte successor uniquement)

Ignore : close-prep, human-tick/pause, dashboard, timeout wrapper (R2).

## Mission

Revue **lecture seule**. Vérifie le branchement des briques réelles via `uses:` (aucun fork YAML).

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).

## Points obligatoires

1. Jobs `isa-build` → `uses: ./.github/workflows/fr-build-parallel.yml` ; `isa-verify` → `fr-verify-parallel.yml` ; `isa-max` → `fr-max-parallel.yml` ; **aucun** fork / copie de ces YAML.
2. `max_parallel` défaut **2** (inputs pipeline + passé aux grilles) ; `timeout_minutes` défaut **28** ; jamais de clé `model` dans les `with:` des jobs briques ; `chain: false` pour vera/serena.
3. `isa-verify` : `retry_blocked: true` (boucle BLOCK→build mono-feature dans la brique) ; porte `no_cache` + `reject_cache_hit` déjà dans `fr-verify-parallel` (cellules verify) — le pipeline ne doit pas les désactiver.
4. `isa-max` : `run_global: true` + `retry_blocked: true` (Max parallèle + Max global).
5. Chaînage : `collect-status` + `successor` vera→…→close-prep ; verify avec `blocked_features` non vide → **pas** d’avance vers max ; jamais `-f model` dans dispatch.
6. Tests : `bash opencode/tests/isa-pipeline-bricks-test.sh` et `bash opencode/tests/isa-pipeline-advance-test.sh` passent.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
