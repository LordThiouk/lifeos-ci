# Revue lot P2 — R1 chaînage / concurrence / wake (PR #94)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p2-chain-timeout-2155` (PR #94 brouillon, HEAD ~`3634ac2`).

## Périmètre STRICT

- `.github/workflows/isa-pipeline.yml`
- `.github/workflows/isa-human-tick.yml` (delta `wake_pipeline` + step wake uniquement)
- `opencode/isa-pipeline-advance.sh`
- `opencode/isa-pipeline-wake.sh`
- `opencode/tests/isa-pipeline-concurrency-test.sh`
- `opencode/tests/isa-pipeline-advance-test.sh`
- `opencode/tests/isa-pipeline-wake-test.sh`
- Intégration **lecture** avec le routeur P1 déjà sur la branche : `opencode/isa-pipeline-router.sh` (ne pas réécrire P1 ; vérifier cohérence seulement)

Ignore le wrapper timeout (`isa-pipeline-timeout.sh`) et ses tests (R2).

## Mission

Revue **lecture seule**. Vérifie le chaînage auto, le verrou de concurrence et le wake opt-in.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).

## Points obligatoires

1. Concurrence : `isa-pipeline.yml` a `concurrency.group` contenant `inputs.target_repo`, `inputs.branch`, `inputs.isa_path` ; `cancel-in-progress: false`.
2. `max_parallel` défaut **2** ; `timeout_minutes` défaut **28** ; jamais `-f model` dans advance/wake.
3. Chaînage : `should-advance` seulement si `status=ok` et `next_step` ∉ {pause-human,done,error,stop-*} ; un seul re-dispatch `isa-pipeline.yml` via CI_TOKEN ; refuse `main`/`master`.
4. Retry BLOCK / feature : max **2** puis pause (`retry-cap`).
5. Wake : `wake_pipeline` défaut **false** (dispatch + call) ; wake seulement si `status=ok` ET wake=true ; timeout/quota/refuse → pas de wake.
6. 0 minute produit pour routeur/dispatch (jobs lifeos-ci) ; cohérence avec routeur P1 (next_step connus, close-prep sans LLM côté décisions Papa).
7. Tests unitaires locaux des points 1–5 passent (`bash opencode/tests/isa-pipeline-{concurrency,advance,wake}-test.sh`).

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
