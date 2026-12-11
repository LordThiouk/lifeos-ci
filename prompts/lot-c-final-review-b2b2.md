# Revue finale lot C — B2b2 (PR #89 lifeos-ci @ b043c2b)

Branche `cursor/lot-c-verify-parallel-a030`. Lecture seule, diff `origin/main...HEAD`.

## Périmètre B2b2 (1 fichier)
- `.github/workflows/_agent-run.yml` **seulement** — delta lot C / `feature` / cache model / `job_name`

N’ouvre pas `fr-fullrun.yml`, `fr-build-*.yml`, `fr-verify-parallel.yml`.

## Interdit
- Aucune modification, commit, push, merge.
- Aucun `REVIEW-*.md` sur la branche.
- Aucun paramètre `model` forcé. Pas de secret. Pas de `sudo`.
- Diff ciblé : `git diff origin/main...HEAD -- .github/workflows/_agent-run.yml` (fichier par fichier, pas le monolithe entier hors delta).

## Points obligatoires
1. Entrée `feature` reçue, validée, scopée (extract ISC / prompt / hash) dans le delta.
2. Validation `job_name` compatible slugs sans `+` (`^[A-Za-z0-9._-]{1,64}$`).
3. Pas d’imposition de model sur verify/build via ce delta (model vide = models.txt).
4. Concurrency / read_only : pas de régression évidente liée au lot C.

## Rapport (sans commit)
Imprime en tête :
`VERDICT: OK` ou `VERDICT: À CORRIGER`
puis bloquants et mineurs.
