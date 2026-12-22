# DIAG — Porte `verify` du run `50646087713` (LordThiouk/lifeos-ci)

Date : 2026-12-20. Branche : `diag/verify-gate-50646087713`, base `2813eb11`.
Diagnostic en lecture seule : aucun code ni workflow modifié ; seul ce rapport est ajouté.

## 0. Limites d'accès au run

- `rg` n'est pas installé sur le runner ; les recherches ont été faites avec l'outil de recherche équivalent (résultats identiques).
- `gh` est présent (`/usr/bin/gh`) mais toute commande `gh ...` est refusée par la politique d'exécution de l'environnement (règle `bash gh *` en deny). Le run `50646087713` et ses logs ne sont donc pas interrogeables depuis ce job ; aucun appel réseau GitHub n'a été tenté.
- Les faits ci-dessous viennent du code de `LordThiouk/lifeos-ci` (`HEAD=2813eb11`), des workflows, et de la branche `fullrun-prompts` (prompt `antenly/fr-01-verify-only.md`, mise à jour par `3fecf547` le 2026-12-20 15:00, qui décrit bien les features F0 à F6 du run). `LordThiouk/lifeos` (`b9779d8`) a été lu uniquement comme référence de format d'ISA.
- Tests existants lancés sur ce code : `verify-raw-tests-test.sh` → 51 ok / 0 ko ; `isa-features-test.sh` → 39 ok / 0 ko ; `verify-workflow-test.sh` → PASS. Ils ne couvrent donc pas les causes ci-dessous.

## 1. `BLOCK aucune commande de test déclarée (verify-test-cmd absent)`

### Où le message est produit

- `opencode/verify-raw-tests.sh:35-42` : `cmd_extract_cmds` ne lit que les lignes du fichier `--prompt` qui commencent par `verify-test-cmd:` (espaces de tête tolérés).
- `opencode/verify-raw-tests.sh:64-69` : si `extract-cmds` ne renvoie rien, `run` écrit seulement `### aucune commande déclarée` dans `raw-tests.log`.
- `opencode/verify-raw-tests.sh:136-140` puis `:160-161` : `gate` transforme ce marqueur (ou l'absence de ligne `### verify-test-cmd:`) en
  `BLOCK aucune commande de test déclarée (verify-test-cmd absent)`.
- `.github/workflows/_agent-run.yml:1470-1485` : l'étape « Tests bruts (verify, mécanique) » appelle
  `verify-raw-tests.sh run --prompt "$RUNNER_TEMP/oc/prompt.md" --dir target --out "$raw"`.
  Le seul fichier lu est donc `$RUNNER_TEMP/oc/prompt.md` (prompt préparé avant l'agent).
- `.github/workflows/_agent-run.yml:1487-1512` : la porte lit `raw-tests.log` ; `:1517-1565` enregistre le verdict.

### Pourquoi le prompt ne contient pas la commande attendue

- Le prompt du run (`fullrun-prompts@3fecf547:antenly/fr-01-verify-only.md:29-31`) dit à l'agent :
  « Déclare explicitement dans `/tmp/task_done.md` une ligne commençant par `verify-test-cmd:` ».
  La ligne 42 demande aussi de recopier cette ligne dans `/tmp/task_done.md`.
  Or `_agent-run.yml` ne lit jamais `/tmp/task_done.md` pour les commandes : il ne lit que `prompt.md`.
- Le prompt préparé par `.github/workflows/_agent-run.yml:583-607` contient la feature, les fichiers, les preuves et la consigne verify,
  mais **aucune** ligne `verify-test-cmd:` n'y est injectée sur `main`.
- Même les exemples du prompt ne matchent pas `verify-raw-tests.sh:37` : le préfixe commence après un backtick/une puce
  (`` `verify-test-cmd: ...` ``), pas en début de ligne. Le parseur ignore donc aussi les exemples du prompt.
- Le log opencode n'est volontairement pas lu (`opencode/verify-raw-tests.sh:136-137`, `.github/workflows/_agent-run.yml:1466-1469`).
  Qu'un agent affiche et exécute la commande dans sa sortie ne peut donc pas satisfaire la porte.

### Correctif déjà écrit mais non fusionné

- Le commit `4c90e8c8` (« fix(verify): hash F6 non vide + injecter verify-test-cmd ») est présent uniquement sur des branches
  `cursor/*` (`origin/cursor/fix-f6-hash-verify-cmds-8189`, `origin/cursor/f6-run-1113a93-5e1f`, etc.), **pas sur `origin/main`**.
  Il ajoute un `test-cmds` dans `isa-features.sh` et injecte les lignes `verify-test-cmd:` dans `prompt.md` entre les lignes actuelles 607 et 608.
- Variante encore plus robuste sur les branches `cursor/*` (`16efd294`, `4662330e`, `5b190dbb`, `bbcae13a`, `dc355034`) :
  commandes dérivées de l'ISA/HEAD et scellées hors du prompt, `prompt.md` non inscriptible, liste blanche/validation des commandes.
  Aucune de ces protections n'est sur `main` : dans le code actuel, `prompt.md` est créé dans `$RUNNER_TEMP/oc` sans `chmod a-w`
  et reste donc modifiable par l'agent (même UID runner), ce qui est aussi un risque de sécurité si on continue à parser ce fichier.

## 2. `BLOCK empreinte de feature vide` (`e3b0c442...`)

### Où le message et le hash sont produits

- `.github/workflows/_agent-run.yml:1533-1534` : `hash=$(isa-features.sh hash "$GITHUB_WORKSPACE/target/$IN_ISA" --feature "$IN_FEATURE" --repo target)`.
  Même appel relatif pour le cache en `.github/workflows/_agent-run.yml:478-479`.
- `opencode/isa-features.sh:487-528` (`cmd_hash`) : concatène les blobs git des fichiers de la feature (`feature_files`)
  et les états cochés des ISC (`feature_isc_states`), trie/déduplique et calcule `sha256sum`.
  Si le fichier temporaire est vide : `opencode/isa-features.sh:525-527` renvoie le SHA-256 du vide `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `opencode/verify-raw-tests.sh:232-241` (`empty-hash`) transforme ce hash en
  `BLOCK empreinte de feature vide (aucun fichier ni critère trouvé)`.
- `.github/workflows/_agent-run.yml:1541-1544` force ensuite `verdict=BLOCK` et `reason` avec ce message.
  Le contrôle de cache `:484-499` refuse aussi un PASS en cache quand le hash est vide.
- Il n'y a **pas de `git diff`** dans `hash` : `changed_files` (`opencode/isa-features.sh:530-533`) ne sert qu'à `changed`/`filter`.
  La portée d'une feature vient uniquement des headings `### F...` dans `## Features` (`opencode/isa-features.sh:92-113`),
  des chemins extraits du corps de feature/table Test Strategy (`:157-197`) et des états `- [x] ISC...` (`:203-244`).

### Cause racine A — chemin `--repo target` relatif : tous les blobs fichiers sont perdus

`opencode/isa-features.sh:507-512` :

```bash
if [ -f "$repo/$p" ]; then
  blob=$(git -C "$repo" hash-object "$repo/$p" 2>/dev/null || true)
  [ -n "$blob" ] && printf '%s\t%s\n' "$p" "$blob" >> "$out"
elif blob=$(git -C "$repo" rev-parse --verify --quiet "HEAD:$p" 2>/dev/null); then
```

Avec `--repo target` (relatif, comme dans `_agent-run.yml:479` et `:1534`) :
- `[ -f "target/$p" ]` est vrai ;
- mais `git -C target hash-object "target/$p"` cherche `target/target/$p` → échec, `blob` vide ;
- la branche `elif ... HEAD:$p` n'est jamais atteinte puisque le `if` a réussi ;
- tous les fichiers existants sont donc exclus du hash. Seuls les `progress:` peuvent rester.

Reproduction sur le code actuel (répertoire temporaire, aucun fichier du dépôt modifié) :
`--repo repo` relatif + ISC en gras → `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` ;
`--repo repo` relatif + ISC normal → hash non vide mais identique quand le fichier change (blob perdu) ;
`--repo "$T/repo"` absolu → hash non vide. Le correctif `hash-object "$p"` existe dans `4c90e8c8` mais n'est pas sur `main`.

### Cause racine B — ISC en gras `**ISC-...**` : les états de progression sont ignorés

`opencode/isa-features.sh:229-239` :

```awk
line = $0
if (line !~ /^[[:space:]]*-[[:space:]]*\[[ xX]\][[:space:]]*(ISC|Bridge)-/) exit next
...
gsub(/\*\*/, "", line)
```

La regex teste `ISC-` ou `Bridge-` **avant** de retirer les `**`. Une ligne du type `- [x] **ISC-3** — ...`
ne matche pas et n'émet aucune ligne `progress:`. Le `gsub` qui suit arrive trop tard.
Le commit non fusionné `4c90e8c8` décrit exactement ce cas (« hash F6 non vide … Sinon aucune ligne progress → hash vide e3b0c442… »)
et déplace le `gsub` avant le test.
Combiné à la cause A (tous les blobs perdus), une feature dont les ISC sont en gras obtient un hash vide → `BLOCK`.

### Cause secondaire C — extraction de chemins incomplète

`opencode/isa-features.sh:147-155` :
- la liste d'extensions ne contient pas `jsonl` ; `<probes.jsonl>` est tronqué en `probes.json` (l'alternative `json` matche avant) ;
- les délimiteurs `<`/`>` ne sont pas retirés (`sed -E 's/[),;:]+$//'` seulement).
Le commit `4c90e8c8` corrige déjà ces deux points mais n'est pas sur `main`.
Si une feature ne cite que des fichiers `.jsonl` (ou via `tool:`), ces fichiers sont perdus, aggravant le hash vide.

### Cause secondaire D — formats d'ISA non couverts (latent)

`parse_features` (`opencode/isa-features.sh:92-113`) exige strictement `## Features` puis `### F<n> · <nom>` (séparateurs `·`, `-`, `–`, `—`).
Le fallback `parse_claims_fallback` (`:115-126`) ne crée qu'une pseudo-feature `ALL`, qui ne matche jamais une feature demandée `F0`/`F6`.
Pour ce run, la matrice de 15 cellules (`fr-verify-parallel.yml:191-196`, 5 features × 3 rôles) prouve que les headings de l'ISA
ont été reconnus (sinon `matrix` aurait été vide). Ce point reste une fragilité générique pour d'autres ISA (ex. table `## Features`).

## 3. Timeout du 15e job (`F6 × code-reviewer`)

Sans les logs du run, plusieurs causes possibles et localisées dans le code :

1. **Plafond opencode interne** : `fr-verify-parallel.yml:57-61` et `:109-113` fixent `timeout_minutes` par défaut à 28.
   `_agent-run.yml:1070` applique `timeout-minutes: 28` au step, mais `:1125-1128` calcule une deadline interne de `(28-5)*60 = 1380 s`
   (23 min). À l'expiration : `status=timeout` (`:1176-1179`, `:1279-1281` ou `:1244-1245`) et la porte
   `verify-status-gate.sh:29-34` renvoie `BLOCK timeout`. Le budget de 23 min est partagé entre tous les modèles de `models.txt`
   (boucle `_agent-run.yml:1172-1223`), donc des bascules de modèles peuvent l'épuiser.
2. **Watchdog de silence de 180 s** : `_agent-run.yml:1163` (`SILENCE_SEC=180`), `:1192-1199` lance `silence-watch.sh`.
   `opencode/silence-watch.sh` tue opencode si le journal ne grossit pas pendant 180 s. Or F6 exécute côté agent une commande lourde
   (venv + installation de dépendances + pytest, cf. `fullrun-prompts@3fecf547:antenly/verify-fr01-f6-raw-tests.md:3` et
   `fr-01-verify-only.md:29-35`) ; si la sortie du shell n'écrit pas dans le journal opencode pendant >180 s, l'agent est coupé
   et classé `timeout` (`_agent-run.yml:1243-1245`).
3. **Timeout des tests bruts** : `opencode/verify-raw-tests.sh:46` fixe `timeout_min=15` (900 s) et `:78-84` applique
   `timeout --kill-after=10s` par commande. L'étape `_agent-run.yml:1481-1482` ne passe pas `--timeout-min` ; une installation
   de dépendances + tests > 15 min renvoie `rc=124` puis `BLOCK commande en échec (rc=124)` (`verify-raw-tests.sh:150-156`).
4. Le timeout global du job est 110 min (`_agent-run.yml:146`) ; il n'est atteignable qu'en cas de blocage cumulé des étapes.
   La porte de collecte a son propre timeout de 15 min (`fr-verify-parallel.yml:243`).
5. F6 est la cellule la plus coûteuse (tests les plus longs) ; le cumul « agent qui exécute les tests + gate qui les rejoue »
   double la durée. Le correctif générique doit rendre ces budgets configurables et éviter qu'un silence pendant une commande
   longue soit interprété comme un modèle muet.

## 4. Plan de correctif 100 % générique (aucun code modifié ici)

Aucun changement n'est nécessaire dans `LordThiouk/lifeos` : tout se joue dans `LordThiouk/lifeos-ci`.
Règles : pas de nom de produit, pas de chemin métier, pas d'ID d'ISC/feature en dur ; tout est dérivé de l'ISA et des prompts.

### 4.1 `opencode/isa-features.sh`

| Lignes | Modification proposée |
|---|---|
| `147-155` | Ajouter `jsonl` **avant** `json` dans les deux listes d'extensions ; retirer `<`/`>` autour des chemins (`sed -E 's/^[<]+//; s/[),;:<>]+$//'`). |
| `203-244` (surtout `229-239`) | Normaliser `**` avant le test de ligne dans `feature_isc_states` (ou regex `(\*\*)?` puis nettoyage). Une case `- [x] **ISC-…**` doit produire `<ISC>\tx`. |
| `487-528` (surtout `505-513`) | Résoudre `repo_abs=$(cd "$repo" && pwd -P)` ; pour un fichier présent : `git -C "$repo_abs" hash-object -- "$p"` (jamais `$repo/$p` avec `-C`) ; sinon fallback `git -C "$repo_abs" rev-parse --verify "HEAD:$p"`. Supprimer le `if/elif` bloquant quand `hash-object` échoue. |
| après `260` (avant `build_groups`) + `main` `644-652` | Ajouter `feature_test_cmds` / sous-commande `test-cmds <isa> --feature <id>` : extraire des commandes de test **de la feature elle-même** (champ/colonne outil de la table de stratégie de test, ou lignes de preuve), avec validation syntaxique et liste blanche d'outils ; aucune commande en dur. Réutiliser le travail des branches `cursor/*` (`4c90e8c8`, `585cb752`, `16efd294`) sans y réintroduire de noms métier. |

### 4.2 `opencode/verify-raw-tests.sh`

| Lignes | Modification proposée |
|---|---|
| `1-13`, `25-43`, `45-69`, `243-255` | Ajouter `--cmds-file <fichier>` (une commande par ligne, `#`/vides ignorés) à `extract-cmds` et `run`, ou faire de `--cmds-file` la source unique du workflow. Conserver `--prompt` pour compatibilité/test. Valider chaque commande (une seule ligne, pas de NUL/CR, refuser les constructions non prévues : substitution/backticks/redirections/background ; accepter les préfixes d'environnement et chaînages `&&` contrôlés si nécessaire). |
| `45-94` | Garder l'exécution `env -i`, sortie dans `--out` + stdout, `### verify-test-cmd:` / `### rc=` inchangés ; ajouter possibilité de passer `--timeout-min` depuis le workflow (défaut configurable, pas de valeur métier). |
| `136-140`, `160-161` | Conserver le fail-closed et les messages exacts (les tests et l'observabilité les attendent) ; éventuellement enrichir `reason` sans changer la sémantique. |

### 4.3 `.github/workflows/_agent-run.yml`

| Lignes | Modification proposée |
|---|---|
| `583-607` | Après la section « Consigne verify », générer les commandes depuis l'ISA de la feature via `$TOOLS_DIR/opencode/isa-features.sh test-cmds ...` et les écrire dans un fichier de commandes dédié (ex. `$RUNNER_TEMP/oc/verify-test-cmds.txt`). Les afficher dans le prompt pour que l'agent connaisse la commande canonique (lignes `verify-test-cmd:` **en début de ligne**, sans backtick/puce), mais ne pas faire du prompt la source de vérité. |
| `1470-1485` | Remplacer `--prompt "$RUNNER_TEMP/oc/prompt.md"` par `--cmds-file` pointant sur le fichier de commandes scellé/généré avant l'agent (copie root-owned dans `$STATE_DIR`, ex. `install -o root -g root -m 0444`, comme `bases` en `:415-423`). Régénérer depuis `git -C target show "<base>:$IN_ISA"` (base figée `$STATE_DIR/bases`, `:406-407`) pour qu'une modification de l'arbre par l'agent ne change ni les commandes ni le hash. |
| `935-946` | `prompt.md` restant lisible par l'agent, ne pas s'y fier pour des données de sécurité ; si le prompt doit rester modifiable, les commandes ne sont lues que depuis la copie scellée. |
| `1533-1534`, `478-479` | Passer `--repo "$GITHUB_WORKSPACE/target"` (absolu) **et** garder le correctif `isa-features.sh` pour les deux formes. |
| `1125-1163` | Rendre `SILENCE_SEC` et le budget de modèles configurables (input/workflow) : un silence pendant une commande longue de test ne doit pas être confondu avec un modèle muet (ex. `OC_SILENCE_SEC` déjà lu à `:1163`, l'exposer et/ou l'augmenter pour verify). |
| `1466-1469` | Mettre à jour le commentaire pour indiquer que la source est le fichier de commandes scellé, jamais la sortie modèle. |

### 4.4 `fr-verify-parallel.yml` (timeout)

- `57-61` et `109-113` : garder un défaut raisonnable mais exposer aussi un timeout de tests bruts (`verify_raw_timeout_minutes`) et le transmettre à `_agent-run.yml`.
- `208-235` : transmettre ce timeout (ou laisser le défaut script) et éviter qu'un test lourd soit simultanément borné à 15 min dans `verify-raw-tests.sh:46`.

### 4.5 Tests de non-régression à ajouter

1. `opencode/tests/isa-features-test.sh` (section hash `91-128`, files `71-83`) :
   - hash avec `--repo` **relatif** depuis le workspace (ex. `cd "$T"` puis `--repo repo`) doit inclure les blobs et être identique au hash avec chemin absolu ;
   - modifier un fichier de la feature doit changer le hash en mode relatif (régression double préfixe) ;
   - fixture avec `- [x] **ISC-…**:` : hash non vide, et changer la case change le hash ;
   - `files` avec `<fichier.jsonl>` retourne `fichier.jsonl` (pas `fichier.json`) ;
   - `test-cmds` : extrait les commandes de la feature, ignore les commandes invalides/étrangères, aucune valeur métier en dur.
2. `opencode/tests/verify-raw-tests-test.sh` (ajouts après les blocs `extract-cmds`/`run`, `14-60`) :
   - `run --cmds-file` exécute les commandes, écrit les mêmes marqueurs `### verify-test-cmd:` / `### rc=`, rc=1 si échec ;
   - fichier vide ou uniquement commentaires → `### aucune commande déclarée` puis `gate` → BLOCK attendu ;
   - commande dangereuse (substitution, backtick, redirection, nouvelle ligne) refusée avant `bash -c` ;
   - non-régression : `verify-test-cmd:` présent seulement dans un exemple indenté/backtick ou dans un texte de prompt ne doit pas être exécuté comme commande.
3. `opencode/tests/verify-workflow-test.sh` (`58-67`, `80-103`) :
   - remplacer l'assertion `--prompt` de l'étape Tests bruts par la présence de `--cmds-file`/fichier scellé ;
   - vérifier que l'étape « Préparer le prompt » invoque `isa-features.sh test-cmds` (ou équivalent) et écrit le fichier scellé hors prompt ;
   - vérifier que l'étape Tests bruts ne lit jamais `opencode.log` ni `task_done.md` (déjà interdit par `:61-63`, conserver) ;
   - vérifier que les appels `hash` utilisent un chemin repo absolu ou que le script est testé en relatif ;
   - vérifier le passage du timeout de tests bruts si ajouté.
4. `opencode/tests/run-all.sh` : les 3 scripts sont déjà listés (`:41`, `:47`, etc.), aucun nouveau fichier de test nécessaire sauf fixtures dédiées.

## 5. Résumé

- **Symptôme 1** : le parseur lit `prompt.md` et attend des lignes `verify-test-cmd:` en début de ligne, alors que les prompts de verify demandent aux agents de déclarer la commande dans `/tmp/task_done.md` (jamais lue par la porte) ; aucune injection mécanique n'existe sur `main`.
- **Symptôme 2** : `hash` reçoit `--repo target` relatif et fait `git -C target hash-object target/$p` (double préfixe → tous les blobs perdus), et `feature_isc_states` ignore les ISC en gras `**ISC-…**` ; les deux se cumulent en hash vide `e3b0c442…`. `.jsonl`/`<>` est un troisième facteur d'extraction.
- **Timeout F6×code-reviewer** : cause probable = deadline opencode de 23 min + watchdog silence 180 s pendant un test lourd, ou timeout brut de 15 min ; logs du run non accessibles (gh interdit sur le runner), donc à confirmer sur les logs du job.
- **Correctifs de référence existants** : commits `4c90e8c8`, `585cb752`, `16efd294`, `4662330e`, `5b190dbb`, `bbcae13a`, `dc355034` sur branches `cursor/*` non fusionnés dans `main` ; les porter/valider de façon générique dans `lifeos-ci` suffit, `LordThiouk/lifeos` n'est pas touché.
