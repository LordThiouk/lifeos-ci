# Revue finale lot C — B2b (PR #89 lifeos-ci)

Branche `cursor/lot-c-verify-parallel-a030`. Lecture seule, diff `origin/main...HEAD`.

## Périmètre B2b (2 fichiers max)
- `.github/workflows/_agent-run.yml` (delta lot C / feature / model cache uniquement)
- `.github/workflows/fr-build-forge-code.yml` (propagation `feature`, comme les autres builds)

N’ouvre pas `fr-fullrun.yml` ni `fr-verify-parallel.yml` (B2a / B1).

## Interdit
- Aucune modification, commit, push, merge.
- **Aucun** `REVIEW-*.md` sur la branche.
- Aucun paramètre `model` forcé. Pas de secret. Pas de `sudo`.

## Points obligatoires
1. Entrée `feature` reçue / validée / scopée (extract ISC, prompt, hash) dans `_agent-run`.
2. `fr-build-forge-code` déclare et passe `feature` à `_agent-run` (même schéma que engineer).
3. Validation `job_name` compatible slugs sans `+`.
4. Pas d’imposition de model sur les runs verify/build via ce delta.

## Rapport (sans commit)
Imprime en tête :
`VERDICT: OK` ou `VERDICT: À CORRIGER`
puis bloquants et mineurs.
