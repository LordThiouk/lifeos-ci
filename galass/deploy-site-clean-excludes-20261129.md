# Corriger les exclusions de `git clean` dans deploy-site.sh

Travail **strictement limité** sur `Galass_backend`, branche déjà poussée
`fix/deploy-site-clean-excludes-20261129`, créée depuis
`staging/ms-lot-plus-19-20261129` @ `7506a4afe26e97931474c8e3d991167060b88810`.

Tu es le seul à écrire le correctif. Ne change rien d'autre que ce qui est
autorisé ci-dessous.

## Fichiers autorisés

1. `scripts/ops/deploy-site.sh` — uniquement la ligne (et le commentaire
   immédiat si utile) qui fait aujourd'hui :

   `git clean -ffdxq -e core/.env -e core/.env.backup -e core/storage -e assets -e .deploy`

2. Un test shell simple, **si faisable**, par exemple sous
   `scripts/ops/tests/deploy-site-clean-excludes.sh` (ou un chemin équivalent
   déjà cohérent avec le dépôt, s'il existe un dossier de tests ops). Le test
   doit créer un dépôt git **temporaire**, y poser des fichiers factices aux
   chemins listés plus bas, lancer `git clean -n` **avec exactement les mêmes
   arguments** que le script (le `-n` est obligatoire dans le test ; ne jamais
   lancer ce `clean` sans `-n` sur un vrai checkout), et vérifier que ces
   chemins seraient conservés. Les caches reconstructibles peuvent être
   signalés comme « seraient enlevés ».

N'ajoute, ne modifie et ne commite **aucun autre fichier**. Pas de workflow,
pas de PHP, pas de migration, pas de documentation, pas d'ISA, pas de
`.env.example`.

## Objectif

Le `git clean -ffdxq` actuel, même avec ses `-e`, peut encore effacer des
fichiers d'exécution utiles ou des sauvegardes (par exemple `core/.env.bak*`,
`core/config/pusher.php`, et d'autres non suivis). Il faut empêcher ça.

Deux options, **préférer la 2 si elle reste simple** :

1. Conserver `git clean -ffdxq` mais protéger explicitement (`-e`) **au
   minimum** :

   - `core/.env`
   - `core/.env.*` (toutes les copies / sauvegardes du type `.env.bak*`,
     `.env.backup`, etc. ; un motif qui couvre `core/.env` et `core/.env.*`
     est acceptable s'il est correct pour `git clean`)
   - `core/config/pusher.php`
   - `.well-known`
   - `account-delete.html`
   - `test-jwks.json`
   - `core/public`
   - `core/database/database.sqlite`
   - `core/vendor`
   - `assets`
   - `core/storage`
   - `.deploy`

2. **Préférable si simple** : ne plus faire un `clean -x` large de tout le
   dépôt. Remplacer par un clean **limité aux caches reconstructibles**
   (par exemple uniquement `core/bootstrap/cache`, éventuellement des `*.tmp`
   de ce cache). Ne pas nettoyer `.env`, vendor, storage, assets, fichiers
   de config non suivis, ni les autres chemins listés ci-dessus.

Ne change rien d'autre dans `deploy-site.sh` (garde-fous, fetch, reset,
composer, migrate, permissions, marqueurs, etc.).

## Contraintes git

- Commits `wip:` après chaque sous-étape utile, puis un commit final clair
  (par ex. `fix(ops): préserver fichiers runtime lors du git clean de deploy-site`).
- Aucun `git push` (le workflow pousse après gitleaks).
- Aucun merge, aucun force-push, aucune poussée vers `main`, `master`,
  `integration/*` ou `staging/*`.
- Reste sur la branche `fix/deploy-site-clean-excludes-20261129`.

## Interdits

- Aucun secret, aucun mot de passe, aucune adresse IP, aucun nom d'hôte de
  staging ou de production dans le code, les commentaires, le test, les
  messages de commit ou les journaux.
- Ne pas déployer, ne pas toucher un serveur, ne pas modifier une base.
- Exclure `node_modules`, `.git`, `dist`, `build`, `vendor`, `.venv` de tout
  `rg` / `grep` / `find` / glob (`rg --glob '!vendor' --glob '!node_modules'`).
  Arrête-toi après deux passes vides.

## Livrable

Sur cette branche uniquement : le `deploy-site.sh` corrigé, et le test shell
s'il est simple à ajouter. Si le test n'est pas faisable proprement, livrer
quand même le correctif du script et l'expliquer dans le message de commit.
