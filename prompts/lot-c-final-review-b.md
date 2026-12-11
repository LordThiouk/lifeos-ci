# Revue finale lot C — workflows (PR #89 lifeos-ci @ cf536e7)

Dépôt déjà cloné : LordThiouk/lifeos-ci sur `cursor/lot-c-verify-parallel-a030` (HEAD attendu `cf536e7`).
Revue **lecture seule** du diff `origin/main...HEAD` — **partie B : workflows**.

## Périmètre B (uniquement)
- `.github/workflows/fr-verify-parallel.yml`
- `.github/workflows/fr-fullrun.yml` (delta verify-parallel / feature / gate)
- `.github/workflows/fr-sign-verify.yml`
- `.github/workflows/fr-build-*.yml` (delta `feature`)
- `.github/workflows/_agent-run.yml` (delta lié)

Ne relis pas les scripts opencode en détail (job A) sauf pour vérifier les appels depuis YAML.

## Interdit
- Aucune modification hors rapport, aucun push, merge, déploiement.
- **Aucun** `-f model` / input model renseigné dans la grille verify-parallel.
- N'affiche jamais de secret. Pas de `sudo`.

## Points obligatoires
1. **Output `status`** de `fr-verify-parallel` pour que `fr-fullrun` `gate` / `only=verify-parallel` ne boucle pas (`status == ok`).
2. **Retry BLOCK** : `start_phase=build` + `feature` propagé jusqu'aux briques build → `_agent-run` (pas rebuild ISA entière sans scope).
3. **Concurrency `fr-sign-verify`** : groupe inclut la feature (pas d'annulation multi-feature).
4. **Slug retry `job_name`** : pas de `+` (`feat_slug`).
5. **max-parallel** borné ; `no_cache` + `reject_cache_hit` ; commentaires/récap PR produit uniquement.
6. Matrice SHA figé ; rôles code-review / silas / forge-audit.

## Rapport final (obligatoire)
Écris `REVIEW-LOT-C-B.md` à la racine avec en tête :
`VERDICT: OK` ou `VERDICT: À CORRIGER`
puis bloquants et mineurs. Commit local du rapport OK ; **pas de git push**.
