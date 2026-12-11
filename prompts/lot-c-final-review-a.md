# Revue finale lot C — scripts (PR #89 lifeos-ci @ cf536e7)

Dépôt déjà cloné : LordThiouk/lifeos-ci sur `cursor/lot-c-verify-parallel-a030` (HEAD attendu `cf536e7`).
Revue **lecture seule** du diff `origin/main...HEAD` — **partie A : scripts / tests**.

## Périmètre A (uniquement)
- `opencode/verify-parallel-plan.sh`
- `opencode/pr-review-comment.sh`
- `opencode/verify-verdict.sh` (delta)
- `opencode/tests/verify-parallel-plan-test.sh`
- `opencode/tests/run-all.sh` (ligne ajout)

Ne lis pas les workflows YAML dans ce job (job B).

## Interdit
- Aucune modification, commit, push, merge, PR, déploiement.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Pas de `sudo`. Diff fichier par fichier (`--stat` d'abord).

## Points obligatoires
1. **Slug `job_suffix`** : features groupées `F1+F2` / défaut isa-features → suffixe sans `+` (ex. `F1_F2`), compatible `^[A-Za-z0-9._-]{1,64}$` de `_agent-run`. Test couvrant groupes / défaut.
2. **PASS feature ⇔ 3 rôles PASS** (`feature-verdict`, `recap-table`) ; BLOCK ne liste que les features en échec.
3. **Commentaires** : helpers postent sur PR **produit** seulement ; truncate borné ; pas de secret loggé.
4. **`--model` / verdict** : persistance / aide cohérentes ; pas d'exigence de model sur le dispatch.
5. Exécute si possible : `bash opencode/tests/verify-parallel-plan-test.sh` et shellcheck des scripts touchés.

## Rapport final (obligatoire)
Écris `REVIEW-LOT-C-A.md` à la racine avec en tête une seule ligne :
`VERDICT: OK` ou `VERDICT: À CORRIGER`
puis bloquants (fichier:ligne) et résidus mineurs. Un commit local autorisé **uniquement** pour ce fichier ; **pas de git push**.
