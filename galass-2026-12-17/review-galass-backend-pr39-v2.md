# Revue pré-merge — LECTURE SEULE — LordThiouk/Galass_backend PR #39

Branche `fix/client-feedback-2026-12-17`, HEAD attendu `de8282f75f7197618cf9bf9fa24d717d51b15fd6`.
Ne modifie aucun fichier, aucun commit, aucun push. N'affiche aucun secret. Exclus `vendor` des recherches. Cite des preuves (fichier:ligne ou sortie réelle) ; n'invente aucun résultat.

## Vérifications
```
git fetch origin main
git rev-parse HEAD
git diff origin/main...HEAD --stat
git diff --name-status origin/main...HEAD
```
Inspecte les fichiers modifiés/ajoutés et vérifie :
1. `Api/Driver/Auth/FirebaseAuthController.php` : sauvegarde optionnelle de `firstname`/`lastname`.
2. `deleteAccount` (Driver + User) + `CheckStatus` : soft-delete (`is_deleted = 1`), révocation de TOUS les tokens Sanctum, rejet des comptes `is_deleted`, anonymisation/libération de `firebase_uid`, `mobile`, `email`, `username` + device tokens, pour permettre une réinscription immédiate avec le même numéro.
3. Admin « Vehicle Unverified » : filtre `vv != Status::VERIFIED` (inclut 0 et 2), page pending intacte.
4. Migration `rider_rules.url` (http/https uniquement), champ admin Blade, exposition dans l'API Driver.
5. Aucun fichier parasite (`.jpg`, `task_done.md`, prompts, comptes rendus) dans le diff.

## Tests
`cd core && php artisan test` puis `git status --porcelain` (doit être vide). Colle la ligne réelle PHPUnit.

## Rapport
Écris `/tmp/task_done.md` avec en 1re ligne `{"status":"pass"}` (ou `{"status":"fail"}` si un bloquant existe), puis `VERDICT: PASS` ou `VERDICT: FAIL`, le SHA vérifié, les 5 points vérifiés, la ligne réelle PHPUnit, l'état de git status, et les éventuels bloquants/risques. Puis arrête-toi.
