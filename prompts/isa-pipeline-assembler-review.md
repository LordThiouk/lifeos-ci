# Revue plan — assembleur ISA (PR lifeos-ci, plan seul)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur la branche `cursor/isa-pipeline-assembler-plan-b11a` (HEAD attendu `d5cf6d7` ou descendant). Diff `origin/main...HEAD` = **un seul** fichier : `docs/plans/isa-pipeline-assembler.md`.

## Mission

Revue **lecture seule** du plan assembleur. Vérifie cohérence avec `main` @ merge #91 (`3502818`).

## Interdit

- Aucune modification, commit, push, merge, undraft, déploiement.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).

## Points obligatoires

1. **Inventaire §0** : les ancres `fichier:ligne` citées existent-elles sur le checkout (échantillonne ≥8 briques : #85 human-tick, #86 reject-cache, #88 models.txt, #89 verify-parallel, #90 max-parallel, #91 build-parallel, vera, close/ISATool) ?
2. **Réemploi strict** : le plan prescrit-il d’appeler les workflows/scripts existants sans les dupliquer ?
3. **Routeur** : bash pur, 0 LLM, table de décision vera→…→close-prep claire et déterministe ?
4. **Chaînage** : fin verte → `isa-pipeline.yml` via `CI_TOKEN` ; wake depuis `isa-human-tick` ; 0 min dépôt produit ?
5. **Garde-fous** : concurrency (repo/branch/isa), `timeout_minutes=28`, `max_parallel` réglable, BLOCK → build mono-feature max 2 essais puis pause, exit 124/137/limit → stop sans relance ?
6. **Dash / close-prep** : 1 commentaire PR produit upsert ; close-prep sans merge ni push main ?
7. **Lots P1–P5** : indépendants, E2E ISA démo only (antenly#97), pas de vraies ISA ?
8. **#84** : le plan s’appuie sans remplacer `agent-run-parallel.md` ?

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: PLAN OK` ou `VERDICT: PLAN À REVOIR` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne du plan ou de main)
  - Résidus mineurs
  - Questions Papa encore ouvertes

Stop. Pas de git.
