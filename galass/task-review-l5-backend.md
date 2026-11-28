# Task — revue sécu helpers E2E KYC (Artemis lot L5) — relance Papa

Agent: **task** (opencode). Lecture seule du diff de la branche `cursor/e2e-kyc-admin-routes-e410` vs `main`. Aucun commit, aucun push, aucun merge.

## Périmètre
`core/config/e2e.php`, `core/bootstrap/app.php`, `core/routes/e2e.php`, `core/app/Http/Middleware/E2eAdminToken.php`, `core/app/Http/Controllers/Api/E2e/KycAdminHelperController.php`, `core/tests/Feature/Api/E2eKycAdminHelperTest.php`, `core/.env.example`.

## Checklist
1. Routes seulement via `config('e2e.routes_enabled')` / `E2E_ROUTES` — **pas** `APP_ENV`.
2. Host ≠ `E2E_ALLOWED_HOST` → refuse ; pas de dump Authorization.
3. Bearer via `hash_equals` vs `E2E_ADMIN_TOKEN_HASH` (config).
4. Floor `id < 900000` → 403.
5. Throttle présent.
6. Routes `approve` / `pending`.
7. Aucun secret / hôte staging réel dans le dépôt (`.env.example` = placeholders only, y compris commentaires).
8. Tests : refus flag/token/host/id bas + succès.

## Sortie (`/tmp/task_done.md` + stdout)
```
VERDICT: PASS|FAIL
FINDINGS:
- [SEVERITY] fichier: résumé (sans adresse, sans valeur secrète)
PREUVE: …
```
INTERDIT : URL réelle, hôte staging, jeton/hash réel.
Si FAIL : correctifs minimaux listés, **ne pas appliquer**.
