# Revue finale lot C — B2a (PR #89 lifeos-ci)

Branche `cursor/lot-c-verify-parallel-a030`. Lecture seule, diff `origin/main...HEAD`.

## Périmètre B2a (2 fichiers max)
- `.github/workflows/fr-fullrun.yml`
- `.github/workflows/fr-build-engineer.yml`

N’ouvre pas les autres `fr-build-*.yml`, `_agent-run.yml`, `fr-verify-parallel.yml` (autres jobs).

## Interdit
- Aucune modification, commit, push, merge.
- **Aucun** `REVIEW-*.md` sur la branche.
- Aucun paramètre `model`. Pas de secret. Pas de `sudo`.

## Points obligatoires
1. `only=verify-parallel` : job grille branché ; `gate` exige `outputs.status == ok` + `head_sha` (pas de boucle quand grille verte).
2. Input `feature` déclaré et propagé aux briques build (dont engineer).
3. `start_phase=build` exclut vera/serena.
4. Aucun `-f model` imposé depuis fullrun vers verify-parallel / builds.

## Rapport (sans commit)
Imprime en tête une seule ligne :
`VERDICT: OK` ou `VERDICT: À CORRIGER`
puis bloquants (`fichier:ligne`) et mineurs.
