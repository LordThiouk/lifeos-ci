# Revue finale lot C — B2b1 (PR #89 lifeos-ci @ b043c2b)

Branche `cursor/lot-c-verify-parallel-a030`. Lecture seule, diff `origin/main...HEAD`.

## Périmètre B2b1 (1 fichier)
- `.github/workflows/fr-build-forge-code.yml` **seulement**

N’ouvre aucun autre workflow.

## Interdit
- Aucune modification, commit, push, merge.
- Aucun `REVIEW-*.md` sur la branche.
- Aucun paramètre `model`. Pas de secret. Pas de `sudo`.

## Points obligatoires
1. Input `feature` déclaré (workflow_dispatch et/ou workflow_call) et passé à `_agent-run`.
2. Schéma cohérent avec les autres briques build (engineer) pour `feature` / timeout / pas de model forcé.
3. Aucun secret hardcodé ; pas de `-f model` dans ce fichier.

## Rapport (sans commit)
Imprime en tête une seule ligne :
`VERDICT: OK` ou `VERDICT: À CORRIGER`
puis bloquants (`fichier:ligne`) et mineurs.
