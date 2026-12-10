# Plan — parallélisation FullRun (`_agent-run`)

**Statut :** plan seulement (aucun workflow modifié dans cette PR).  
**Révision :** décisions Papa (2026-12-10) + traitement revue opencode « PLAN À REVOIR » (PR #84).  
**Objectif :** accélérer les FullRun ISA (vera → serena → build → verify → max → close) sans affaiblir les garde-fous (acteur LordThiouk, `ISA_STAMP_KEY`, jamais `main`/`master`, pas de fusion auto).

Références d’existant `fichier:ligne` = `LordThiouk/lifeos-ci` sauf mention contraire (`galass-ci`, `lifeos`).

---

## Décisions Papa (figées)

| # | Décision |
| --- | --- |
| 1 | **Un seul** workflow `/human-tick` dans **lifeos-ci**, réutilisable par les dépôts produit. Galass `isa-human-tick` **reste** jusqu’à preuve sur Antenly ; migration ultérieure, **sans y toucher maintenant**. |
| 2 | Build **par feature** : **mêmes agents de build qu’aujourd’hui** (aditi-ui, engineer, anvil, forge-code) ; `max-parallel=3` par défaut, entrée réglable. |
| 3 | Signature carry **seulement après regroupement**, sur le **SHA final** de la branche PR, **ISC par ISC**. |
| 4 | `no_cache` **forcé** pour **vera**, **verify** et **max** ; tout verdict `model=cache` y est **rejeté**. Cache **autorisé** pour les autres étapes (serena, builds, …). |
| 5 | Revues et récaps en commentaire sur la **PR du dépôt produit** concerné. |
| 6 | Max : **1 job/feature en parallèle**, puis un **Max global court** pour la cohérence d’ensemble. |
| 7 | Boucle **par feature** : un BLOCK verify renvoie **seulement cette feature au build** (jamais vera/serena). Les autres features **gardent leur PASS** si leurs ISC n’ont pas changé. État verify : toujours sur sa branche `verify/*`. |

---

## Traitement point par point — revue opencode « PLAN À REVOIR »

| # | Point revue | Correction dans ce plan |
| --- | --- | --- |
| R1 | Branche d’état verify codée en dur `verify/$slug/$fslug/$IN_AGENT` ; conflit si `…/role-<run_id>` | **Réutiliser les noms existants** (`_agent-run.yml:410`, `:1607`). La grille parallèle est feature×rôle : chaque cellule a un `(fslug, role)` unique. Concurrency `_agent-run.yml:125` (repo+branch+job+feature) + un job name distinct par rôle empêchent deux écritures sur la même ref. **Pas** de suffixe `run_id` sur `verify/*` ; `fr-sign-verify.yml:100-104` continue de lire les noms fixes. |
| R2 | `gate`/`loop` globaux non adaptés (1 échec → relance tout depuis build) | Décision **7** : boucle **par feature** uniquement vers **build** ; vera/serena hors boucle. Adapter `fr-fullrun.yml:320-359` (gate) et `:361+` (loop) dans le lot C/B : un BLOCK verify d’une feature ne relance pas les features encore PASS (hash ISC inchangé). |
| R3 | Multi-dépôts (`extra_repos`) : « la branche PR » au singulier | Décision **5** : commentaires sur la PR du **dépôt produit** (`target_repo`). Build : branches `build/…` et merge-back **par dépôt** listé (cible + extras autorisés). Helper résout la PR ouverte `--head <branch>` sur ce dépôt (`gh pr list`, pattern `_agent-run.yml:1480-1481`). |
| R4 | `fr-completeness-pre.yml` absente | Hors grille parallèle. **Une** exécution de complétude/signature pré-chaîne reste unique (inchangée). Les lots ne la dupliquent pas. |
| R5 | `issue_comment` tourne sur la branche par défaut ; permissions ; injection ISC | Workflow lifeos-ci : `workflow_call` + `workflow_dispatch` + déclencheur commentaire **ou** `repository_dispatch` depuis le dépôt produit. Permissions explicites : `pull-requests: write`, `contents: write` (cible via `CI_TOKEN`). Parse ISC : regex `^ISC-[A-Za-z0-9._-]{1,64}$` uniquement ; corps ancré `^/human-tick\b`. |
| R6 | `human-verify`, checkout cible, mapping ISC→feature non précisés | Après chaque tick : `ISATool.ts human-verify`. Checkout head SHA de la PR produit. Mapping ISC→feature via `isa-features.sh` (liste ISC par feature) pour le résumé preuve ; le tick reste **par ISC**, pas par feature. |
| R7 | Verify-only : PR produit peut ne pas exister | Avant tout `gh pr comment` : exiger une PR ouverte pour `head=branch` sur le dépôt produit ; sinon échec explicite (« crée/ouvre la PR d’abord ») — pas de commentaire orphelin. Aligné sur création draft au build (`:1477-1491`). |
| R8 | N Max concurrents peuvent écraser le carry / step close | Décision **6** : jobs Max **par feature** = revue seule (commentaire + verdict feature), **sans** signature carry globale. Puis **un** Max global court (séquentiel) signe / clôt la cohérence sur le SHA final. |
| R9 | Overlap fichiers ISA partiel ; TTL branches | Critère B : overlap sur union `isa-features.sh files` + chemins Test Strategy ; documenter limite. TTL : branches `build/<isa>/…-<run_id>` effaçables après merge-back OK ou après N jours (job doc / manuel) — pas de force-delete de la branche PR. |
| R10 | Tests CI `shellcheck` / `actionlint` / `run-all.sh` | Chaque lot ajoute tests shell + YAML valides ; critères d’acceptation exigent vert sur `ci.yml` (jobs scripts + gitleaks). |

**Verdict post-révision (R1–R10) :** R1 tranché (réemploi `verify/*`) ; R2 tranché en **intention** (boucle par feature) — le **mécanisme** est détaillé ci-dessous et dans le lot C (entrée `feature` sur `fr-fullrun`, plus un dispatch mono-feature).

### Compléments suite 2ᵉ revue opencode (résidus)

| Résidu | Correction plan |
| --- | --- |
| D3 API ISC-par-ISC absente (`FullRunSignBuild` = `--feature/--agents`) | **B** signe après merge-back en **bouclant les ISC de chaque feature** via l’API existante `--feature` (une signature step build/verify par feature regroupée), **ou** lot LifeOS préalable si Papa exige une empreinte littéralement ISC-par-ISC hors feature. Critère B : pas de sign sur `build/…` intermédiaires. |
| D4 vera sans chemin cache aujourd’hui | `no_cache` seul est **inerte** sur vera (cache chargé seulement si `read_only_target && isa_path`, `_agent-run.yml:399`). Porte utile = flag explicite `reject_cache_hit` (échec si `model=cache` dans `oc-result`), branché sur vera/verify/max. Verify/max : `no_cache=true` **et** `reject_cache_hit`. |
| R2 `fr-fullrun` sans entrée `feature` | Lot **C** ajoute `feature` (string, défaut vide) à `fr-fullrun.yml` et un mode `only_feature` / dispatch `start_phase=build` + `feature=F…` pour le retry ; le `loop` global actuel (`:361+`) est remplacé ou court-circuité quand `feature` est posé. |
| R8 Max // sérialisé par concurrency `agent-{repo}-{branch}` | Jobs Max/**feature** : `read_only_target=true` (ou concurrency élargie type verify `:125`) + **persistance** du verdict (branche `verify/<isa>/<feature>/max` ou artifact + commentaire). Max **global** : seul job non-read-only / signature close, **après** la matrice. |
| `fr-sign-verify` = `workflow_dispatch` seul | Lot **C** : ajouter `workflow_call` miroir des inputs pour invocation depuis la matrice. |
| Commentaires `extra_repos` | Décision 5 = PR du dépôt **dont le diff est revu**. Build multi-repo : une PR (ou commentaire) **par dépôt** poussé ; verify/max ciblent `target_repo` sauf revue explicitement scoped à un extra. |
| R4 completeness | Confirmer : `fr-completeness-pre` reste un workflow **manuel/séparé**, non branché dans `fr-fullrun` ; les lots ne l’inventent pas dans la grille. |

---

## A. Validation humaine facile (`/human-tick`)

### Existant

| Élément | Où |
| --- | --- |
| Garde acteur `LordThiouk` | `_agent-run.yml:119` |
| `ISA_STAMP_KEY` (mask, fichier `0600`, ≥ 64 hex) | `_agent-run.yml:80-81`, `:644-667` |
| Galass `isa-human-tick.yml` (`workflow_dispatch`, une ISC) | `galass-ci/.github/workflows/isa-human-tick.yml` — **conservé tel quel** (décision 1) |
| LifeOS `human-tick` / `human-verify` (exit 3 sans clé, 4 si non `[scope:human]`) | `lifeos/…/ISATool.ts`, `HumanTick.ts` |
| Fixture `[scope:human]` | `opencode/tests/fixtures/isa-driver-lot.md:55` |
| Aucun `gh pr comment` aujourd’hui | `_agent-run.yml:1477-1491` ; `notify.sh` = webhook |

### Conception (décisions 1, 5)

1. **Un workflow** `.github/workflows/isa-human-tick.yml` dans **lifeos-ci**, exposé en `workflow_call` (réutilisable depuis Antenly / Rider / …) + `workflow_dispatch` + entrée commentaire PR (`/human-tick ISC-x …`) sur le dépôt qui l’appelle ou via dispatch vers lifeos-ci.
2. Auteur / `triggering_actor` = `LordThiouk` sinon no-op.
3. Lister les candidats `[scope:human]` ouverts (**jamais** écrire ce marqueur).
4. Pour chaque ISC demandée valide : `human-tick` puis `human-verify` avec `ISA_STAMP_KEY` env-only ; evidence gabarit (PR#, SHA, run) ≥ 20 car.
5. Preuve + échecs en **commentaire sur la PR produit** ; gitleaks ; push FF head ; concurrency `isa-human-tick-<repo>-<branch>`.
6. **Ne pas modifier** galass `isa-human-tick.yml` ; migration documentée en lot ultérieur après preuve Antenly.

### Fichiers (lot A)

- `.github/workflows/isa-human-tick.yml` (nouveau, lifeos-ci)
- `opencode/human-tick-pr.sh` (parse, candidats, preuve)
- `opencode/tests/human-tick-pr-test.sh`
- `README.md` (section `/human-tick`)

### Risques

- Course avec build sur la même branche → concurrency + rebase.
- Déclencheur depuis défaut GitHub → privilégier `workflow_call` depuis le produit + commentaire local qui dispatch.

### Critères d’acceptation

- Non-LordThiouk : ISA inchangée.
- Clé absente/invalide : refus + commentaire, aucune coche.
- Seules ISC `[scope:human]` ; jamais d’auto-marquage scope.
- Preuve (ISC, SHA, run) sur la PR **produit** ; `human-verify` OK ; gitleaks clean.
- Galass `isa-human-tick.yml` **byte-identique** (aucune touche).

### E2E Antenly (lot A)

Sur une ISA démo Antenly (branche feature + PR ouverte) : poster `/human-tick ISC-…` (case human) → coche + preuve ; tenter une ISC non-human → refus ; compte non autorisé → no-op.

---

## B. Build multi-branches (grille par feature)

### Existant

| Élément | Où |
| --- | --- |
| 4 builds // par rôle, une branche | `fr-fullrun.yml:134-212` |
| Concurrency `agent-{repo}-{branch}` | `_agent-run.yml:124-126` |
| Push FF + rebase ; conflit = échec | `:1419-1445` |
| `isa-features.sh` list/files/hash | `opencode/isa-features.sh` |
| Signature carry build actuelle | `_agent-run.yml:1501+` (`sign_carry_step`) |

### Conception (décisions 2, 3, 7)

1. Planificateur : features + graphe d’overlap fichiers → ordre (disjoints //, overlap série).
2. Par feature : enchaîner les **mêmes agents build qu’aujourd’hui** (aditi-ui, engineer, anvil, forge-code — comme `fr-fullrun`) sur  
   `build/<isa-slug>/<feature>-<run_id>` coupée au **même SHA** initial de la branche PR.
3. `timeout_minutes=28` ; `max-parallel` **défaut 3**, input réglable.
4. Concurrency par branche de job (pattern existant).
5. **Regroupement** ordonné vers la branche PR ; conflit → stop + commentaire PR produit ; jamais `--force` / `main`.
6. **Après** merge-back réussi uniquement : signature carry sur le **SHA final**, **ISC par ISC** (pas sur les branches `build/…` intermédiaires). Désactiver / contourner `sign_carry_step` pendant les jobs feature.
7. Si une feature revient du verify (décision 7) : **re-build cette feature seule** (nouvelle coupe au SHA courant de la PR), sans vera/serena.

### Fichiers (lot B)

- `.github/workflows/fr-build-parallel.yml`
- `opencode/feature-overlap.sh`
- `fr-build-*.yml` : propager entrée `feature` vers `_agent-run` ; `fr-fullrun.yml` appelle la grille
- Pendant jobs `build/…` : **pas** de `sign_carry_step` **et** **pas** de `pr_for` (évite une draft PR par branche intermédiaire — `_agent-run.yml:1477-1491`) ; sign + PR uniquement sur la branche produit après regroupement
- Helper signature post-merge : boucle `--feature` (API actuelle) sauf si Papa exige un lot LifeOS ISC-strict
- Tests overlap, conflit merge, max-parallel, pas de sign/`pr_for` avant regroupement

### Risques

- API signature ISC-par-ISC absente de `lifeos_ref` → échec explicite (comme `fr-sign-verify.yml:124-126`).
- Annotations fichiers ISA incomplètes → faux //.

### Critères d’acceptation

- Même SHA parent pour toutes les `build/…` d’un run.
- Overlap fichiers → jamais //.
- `max-parallel` défaut 3, respecté ; timeout 28.
- Aucune signature carry avant regroupement ; après : SHA = HEAD PR, ISC par ISC.
- Conflit merge-back → rouge + commentaire produit ; pas de force-push.
- Chemin FullRun séquentiel actuel non régressé (flag / `only`).

### E2E Antenly (lot B)

ISA démo ≥ 2 features (1 overlap fichiers, 1 disjointe) : grille → merge-back → une seule signature sur SHA final ; relance d’une feature ne rejoue pas vera.

---

## C. Verify en parallèle + boucle par feature

### Existant

| Élément | Où |
| --- | --- |
| 3 briques, `feature`, `no_cache`, `read_only_target` | `fr-verify-*.yml` |
| Cache → `model=cache` ; `no_cache` ignore hit | `_agent-run.yml:396-444` |
| État `verify/<isa>/<feature>/<role>` | `:410`, `:1598-1671` |
| `fr-sign-verify` 3 PASS → sign step 5 | `fr-sign-verify.yml` |
| Verify séquentiel dans FullRun | `fr-fullrun.yml:214-287` |

### Conception (décisions 4, 5, 7 + R1)

1. Matrice `feature × {code-review, silas, forge-audit}` ; SHA figé ; `read_only_target=true`.
2. **Réutiliser** `verify/<isa>/<feature>/<role>` (pas de `run_id`).
3. **`no_cache=true` forcé** ; si output `model=cache` → **échec** (porte dédiée dans `_agent-run` ou wrapper).
4. Commentaire **complet** par cellule + **récap tableau** sur la PR **produit** (PR doit exister).
5. Feature PASS ⇔ 3 rôles PASS au hash courant → alors `fr-sign-verify` pour cette feature.
6. **Boucle** : BLOCK → dispatch build **de cette feature seule** ; features dont le hash ISC/files est inchangé **conservent** leur PASS (relecture `verify-verdict.sh get`) ; **jamais** retour vera/serena.
7. Vera (lot transversal / prérequis) : même règle `no_cache` + rejet `model=cache` (décision 4) — patch minimal `_agent-run` / `fr-plan-vera` dans le lot qui touche vera ou un lot « portes cache » partagé.

### Fichiers (lot C)

- `.github/workflows/fr-verify-parallel.yml`
- `_agent-run.yml` : garde rejet `model=cache` quand `no_cache` ou flag `reject_cache_hit` (vera/verify/max)
- `opencode/pr-review-comment.sh`
- `fr-fullrun.yml` : entrée `feature` + remplacement/court-circuit du `loop` global par retry **mono-feature** → build
- `fr-sign-verify.yml` : ajouter `workflow_call` (aujourd’hui dispatch seul)
- `fr-plan-vera.yml` : propager `no_cache=true` (porte défensive D4)
- Tests : cache hit → rouge ; 2/3 PASS → feature BLOCK ; loop ne touche pas vera ; dispatch `feature=F1` ne relance pas F2

### Risques

- Volume commentaires → tronquer + artifact si > limite GitHub.
- SHA PR bouge pendant grille → planificateur fige `head_sha`.

### Critères d’acceptation

- Même SHA ; `no_cache` toujours true sur verify (et vera/max).
- `model=cache` → job rouge.
- Commentaires + récap sur PR produit ; feature PASS ⇔ 3×PASS.
- BLOCK feature F → rebuild F seulement ; G avec ISC inchangées reste PASS.
- État toujours sur `verify/*` dédié ; pas de push branche feature.

### E2E Antenly (lot C)

Deux features : forcer BLOCK sur F1 (un rôle) → seul F1 repart en build ; F2 PASS conservé ; commentaires visibles sur la PR Antenly ; aucun `model=cache` accepté.

---

## D. Max parallèle + Max global court

### Existant

| Élément | Où |
| --- | --- |
| `fr-close-max.yml` + `feature` | `fr-close-max.yml:46-50`, `:149-168` |
| Un seul max en FullRun | `fr-fullrun.yml:289-314` |

### Conception (décisions 4, 5, 6)

1. Grille **1 Max / feature** en parallèle (SHA post-verify) ; `no_cache` forcé + rejet `model=cache`.
2. Pour permettre le vrai // : `read_only_target=true` (groupe concurrency élargi comme verify) **et** écriture du verdict sous `verify/<isa>/<feature>/max` (même schéma que les rôles verify).
3. Chaque job : revue complète en commentaire PR **produit** ; **pas** de signature carry globale.
4. Puis **un** job **Max global court** (séquentiel, après `needs:` de toute la matrice) : lit les verdicts `…/max`, cohérence d’ensemble ; rouge si une feature Max est BLOCK/absente. **Clarification** : `_agent-run` ne signe le carry qu’en `CHAIN_PHASE=build` (`sign_carry_step`, `:1503`) — le Max global **ne réutilise pas** cette signature ; il enchaîne preflight/close LifeOS (ou brique dédiée) sans inventer un `sign_carry` close inexistant.
5. Commentaire récap tableau features + ligne Max global.

### Fichiers (lot D)

- `.github/workflows/fr-max-parallel.yml` (matrice read-only + job global)
- `fr-close-max.yml` : support `read_only_target` / `no_cache` pour le mode feature
- Branchement `fr-fullrun.yml`
- Réutilise `pr-review-comment.sh` + `verify-verdict.sh` pour persister/lire Max/feature
- Tests : feature BLOCK → global rouge ; deux Max/feature // (concurrency) ; global après matrice seulement

### Critères d’acceptation

- N features → N Max // (pas sérialisés sur `agent-{repo}-{branch}` seul) puis 1 Max global.
- Verdicts Max/feature persistés et lisibles par le global.
- `no_cache` + rejet cache sur tous.
- Revues sur PR produit ; close OK seulement si toutes features Max PASS **et** Max global PASS.
- Pas de merge auto / pas de push `main`.

### E2E Antenly (lot D)

Après verify vert sur l’ISA démo : N commentaires Max feature + 1 Max global ; simuler BLOCK feature → global ne passe pas.

---

## Lots indépendants — ordre et périmètre

| Lot | Contenu | Dépendances | Ordre |
| --- | --- | --- | --- |
| **A** | `/human-tick` lifeos-ci réutilisable ; preuve PR produit ; tests ; doc | Aucune (LifeOS tools déjà là) | **1** |
| **Porte cache** (sous-lot A′ ou début C) | `no_cache` forcé + rejet `model=cache` pour vera / verify / max | Peut merger avant C | **1b** (avec A ou juste avant C) |
| **C** | Grille verify feature×3 ; commentaires ; boucle feature→build ; gate/loop | Porte cache ; `verify/*` existant | **2** |
| **D** | Max/feature // + Max global court | C (signatures verify feature) | **3** |
| **B** | Grille build/feature ; merge-back ; sign ISC-par-ISC post-merge | Boucle C utile mais B testable seul | **4** (le plus risqué) |
| **M** (plus tard) | Migrer / retirer galass `isa-human-tick` | Preuve A sur Antenly | **Après** |

Chaque lot : PR séparée possible ; critères + E2E Antenly ci-dessus ; `shellcheck` / `actionlint` / tests ajoutés verts.

---

## Synthèse écarts (après décisions)

| Volet | Déjà là | Manque (lots) |
| --- | --- | --- |
| A | ISATool human-* ; galass dispatch (conservé) | Workflow lifeos-ci réutilisable + `/human-tick` + preuve PR produit |
| B | Builds par rôle ; concurrency ; isa-features | Grille feature ; `build/…` ; overlap ; merge-back ; sign **après** ; max-parallel=3 |
| C | feature, read-only, verify/*, no_cache optionnel, sign-verify | Matrix // ; no_cache+rejet cache ; commentaires ; boucle par feature |
| D | max + feature input | Matrix Max ; Max global court ; no_cache+rejet ; commentaires |
| Transversal | — | Porte `model=cache` vera/verify/max ; commentaires dépôt produit |

---

## Ce qui reste à décider

1. **ISA Antenly de démonstration** : chemin exact (`isa_path`) et repo pour les E2E des lots.
2. **D3 strict** : suffît-il de signer **par feature** (API actuelle `--feature/--agents`) après merge-back, ou faut-il un lot LifeOS « une empreinte par ISC » avant B ?
3. **TTL** branches `build/…` (7 j ? 30 j ?) et qui les efface.
4. **Troncature** commentaires : seuil avant artifact (ex. 60 k).
5. **Déclencheur human-tick** Antenly : `workflow_call` local vs `repository_dispatch` → lifeos-ci.
6. **extra_repos** : en verify/max, commente-t-on seulement `target_repo`, ou aussi chaque extra modifié ?

---

## Hors scope de cette PR (document seul)

- Aucune modification de workflow YAML exécutable.
- Aucun merge, aucun push sur `main`.
- Aucun paramètre `model` imposé.
- Aucun secret affiché.
- Aucune modification de `galass-ci` `isa-human-tick.yml`.
