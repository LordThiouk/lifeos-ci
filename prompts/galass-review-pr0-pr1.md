# Tâche : revue de code lecture seule — PR #25 et PR #27 (Galass_backend)

Dépôt déjà cloné : LordThiouk/Galass_backend
Branche déjà poussée (ne pas la modifier) : celle du checkout CI.

## Objectif
Faire une revue de sécurité et de correction, **lecture seule**, des deux PR ci-dessous, chacune contre `origin/integration/ms-lot-20261129`. Produire un verdict clair par PR.

- PR #25 : `fix/pr0-staging-code-to-integration-20261130` → `integration/ms-lot-20261129`
- PR #27 : `fix/pr1-isc39-test-ev-20261130` → `integration/ms-lot-20261129`

## Interdit
- Aucune modification de fichier, aucun commit, aucun push, aucun force-push, aucun merge, aucune PR, aucun déploiement, jamais main/master.
- Aucun `git checkout` qui déplace HEAD si tu peux t'en passer : utilise `git fetch` (si les refs sont déjà là, ne refetch pas si ça exige un login) et `git diff` entre les refs `origin/…`.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging. N'affiche pas `.env`. Si un secret apparaît dans un diff, signale uniquement le chemin et le type, jamais la valeur.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build`, `vendor`. Arrête-toi après deux recherches vides.
- Pas de `sudo`.

## Marche à suivre
1. Note `git rev-parse HEAD` et `git branch --show-current`. Vérifie que les refs existent :
   - `origin/integration/ms-lot-20261129`
   - `origin/fix/pr0-staging-code-to-integration-20261130`
   - `origin/fix/pr1-isc39-test-ev-20261130`
2. Pour chaque PR, lance exactement :
   - PR 25 : `git diff origin/integration/ms-lot-20261129...origin/fix/pr0-staging-code-to-integration-20261130`
   - PR 27 : `git diff origin/integration/ms-lot-20261129...origin/fix/pr1-isc39-test-ev-20261130`
   Liste aussi les fichiers (`--stat` / `--name-only`).
3. Revue, points obligatoires :

   **PR 25 (code staging → integration, routes E2E KYC + deploy-site.sh)**
   - Les routes E2E sont-elles bien gardées : token **hashé** (pas de secret en clair), activées seulement en environnement **non-prod**, **allowlist** des actions/routes ?
   - `deploy-site.sh` (et son test) : aucune suppression dangereuse (pas de `rm -rf` large hors d'un répertoire clairement borné, pas d'écriture hors cible) ?
   - Aucun secret commité (clés, tokens, mots de passe, .env, adresses à ne pas exposer) ?
   - Le diff ne doit porter que le code annoncé (helpers KYC E2E, middleware, config, test, deploy-site.sh et son test) — signaler tout hors-sujet.

   **PR 27 (test ISC-39 + fichiers EV, sans ISA)**
   - Le diff du test se limite-t-il à `test_isc39_wire_contract_channel_event_envelope` et à l'import `PrivateChannel` dans `core/tests/Feature/MultiStop/MultiStopStopCompletedEventTest.php` ?
   - Les seuls autres ajouts sont-ils sous `MEMORY/WORK/20261006-galass-regression-multistop/_ephemeral/EV-local-20261128/` et `EV-staging-20261127/` ?
   - **Aucune ligne** sous `MEMORY/**/ISA.md` (ni ailleurs d'ISA) dans le diff ?
   - Aucun secret dans les fichiers EV (si oui : chemin + type, pas la valeur) ?

4. Verdict par PR : `APPROVE` si rien de bloquant ; `CHANGES` s'il faut modifier quelque chose avant merge. Pour `CHANGES`, citer `fichier:ligne` et le problème.

## Rapport final (obligatoire, en clair dans la sortie)
Inclus exactement ces deux lignes, seules sur leur ligne, après la justification :

VERDICT PR25: APPROVE
ou
VERDICT PR25: CHANGES

et

VERDICT PR27: APPROVE
ou
VERDICT PR27: CHANGES

Puis, s'il y a des points bloquants, une liste courte `fichier:ligne — raison`. Puis arrête-toi.
