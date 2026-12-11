# Revue finale lot C — B2 fullrun/builds/_agent-run (PR #89 @ cf536e7+)

Dépôt cloné : LordThiouk/lifeos-ci sur `cursor/lot-c-verify-parallel-a030`.
Revue **lecture seule** du diff `origin/main...HEAD` — **sous-revue B2**.

## Périmètre B2 (uniquement)
- `.github/workflows/fr-fullrun.yml` (delta verify-parallel / feature / gate / loop)
- `.github/workflows/fr-build-aditi-ui.yml`, `fr-build-anvil.yml`, `fr-build-engineer.yml`, `fr-build-forge-code.yml` (delta `feature`)
- `.github/workflows/_agent-run.yml` (delta lié lot C / feature / model cache)

N’ouvre pas en détail `fr-verify-parallel.yml` / `fr-sign-verify.yml` (B1) sauf pour vérifier les appels.

## Interdit
- Aucune modification, commit, push, merge.
- **Ne crée aucun** `REVIEW-*.md` sur la branche.
- Aucun paramètre `model` forcé. Aucun secret. Pas de `sudo`.

## Points obligatoires
1. `only=verify-parallel` : job grille branché ; `gate` lit `outputs.status == ok` (pas de boucle infinie quand grille verte).
2. `feature` propagé `fr-fullrun` → briques build → `_agent-run` (retry mono-feature réel).
3. `start_phase=build` exclut vera/serena comme prévu.
4. Validation `job_name` / `feature` cohérente avec slugs sans `+`.
5. Pas d’input `model` imposé aux dispatches verify-parallel depuis fullrun.

## Rapport final (obligatoire)
Sans commit, imprime :

```
VERDICT: OK
```
ou
```
VERDICT: À CORRIGER
```

Puis bloquants et mineurs. Une seule ligne `VERDICT:` en tête.
