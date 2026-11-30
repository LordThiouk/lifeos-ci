# Tâche : revue de code lecture seule — PR #25 seule (Galass_backend)

Dépôt déjà cloné : LordThiouk/Galass_backend (ne pas modifier la branche du checkout).
Revue **lecture seule** de la PR #25 : `fix/pr0-staging-code-to-integration-20261130` → `integration/ms-lot-20261129`. Une seule PR dans ce job.

## Interdit
- Aucune modification de fichier, aucun commit, aucun push, aucun force-push, aucun merge, aucune PR, aucun déploiement, jamais main/master.
- Aucun `git checkout` qui déplace HEAD si tu peux t'en passer : utilise `git fetch` (si les refs sont déjà là, ne refetch pas si ça exige un login) et `git diff` entre les refs `origin/…`.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging. N'affiche pas `.env`. Si un secret apparaît dans un diff, signale uniquement le chemin et le type, jamais la valeur.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build`, `vendor`. Arrête-toi après deux recherches vides.
- Pas de `sudo`.

- N'affiche jamais le diff complet d'un coup : `--stat` d'abord, puis fichier par fichier avec `git diff ... -- <fichier>`.

## Marche à suivre
1. Vérifie que `origin/integration/ms-lot-20261129` et `origin/fix/pr0-staging-code-to-integration-20261130` existent.
2. `git diff --stat origin/integration/ms-lot-20261129...origin/fix/pr0-staging-code-to-integration-20261130`, puis lis chaque fichier séparément.
3. Points obligatoires :
**PR 25 (code staging → integration, routes E2E KYC + deploy-site.sh)**
   - Les routes E2E sont-elles bien gardées : token **hashé** (pas de secret en clair), activées seulement en environnement **non-prod**, **allowlist** des actions/routes ?
   - `deploy-site.sh` (et son test) : aucune suppression dangereuse (pas de `rm -rf` large hors d'un répertoire clairement borné, pas d'écriture hors cible) ?
   - Aucun secret commité (clés, tokens, mots de passe, .env, adresses à ne pas exposer) ?
   - Le diff ne doit porter que le code annoncé (helpers KYC E2E, middleware, config, test, deploy-site.sh et son test) — signaler tout hors-sujet.

   
4. Verdict : `APPROVE` si rien de bloquant, sinon `CHANGES` avec `fichier:ligne — raison`.

## Rapport final (obligatoire)
Dès que tu as fini la revue, écris cette ligne seule :

VERDICT PR25: APPROVE
ou
VERDICT PR25: CHANGES

Puis la liste courte des points bloquants s'il y en a. Ne t'arrête jamais sans avoir écrit la ligne VERDICT ; si tu manques de temps, écris le verdict sur ce que tu as lu en précisant « partiel ».
