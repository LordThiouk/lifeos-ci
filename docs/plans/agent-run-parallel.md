# Plan — parallélisation FullRun (`_agent-run`)

**Statut :** plan seulement (aucun workflow modifié dans cette PR).  
**Révision :** décisions Papa (2026-12-10, complément soir) + traitement revue opencode (PR #84).  
**Objectif :** accélérer les FullRun ISA (vera → serena → build → verify → max → close) sans affaiblir les garde-fous (acteur LordThiouk, `ISA_STAMP_KEY`, jamais `main`/`master`, pas de fusion auto).

Références d’existant `fichier:ligne` = `LordThiouk/lifeos-ci` sauf mention contraire (`galass-ci`, `lifeos`).

---

## Décisions Papa (figées)

| # | Décision |
| --- | --- |
| 1 | **Un seul** workflow `/human-tick` dans **lifeos-ci**, réutilisable par les dépôts produit. Galass `isa-human-tick` **reste** jusqu’à preuve sur Antenly ; migration ultérieure, **sans y toucher maintenant**. |
| 2 | Build **par feature** : **mêmes agents de build qu’aujourd’hui** (aditi-ui, engineer, anvil, forge-code) ; `max-parallel=3` par défaut, entrée réglable. |
| 3 | Signature carry **seulement après regroupement**, sur le **SHA final** de la branche PR. Cible : **ISC par ISC** (texte, case, preuve, `[@sha]`) — règle Papa du **2/12**. L’API **par feature** (`--feature/--agents`) n’est qu’une **transition** jusqu’au **lot LifeOS** ISC-strict. |
| 4 | `no_cache` **forcé** pour **vera**, **verify** et **max** ; tout verdict `model=cache` y est **rejeté**. Cache **autorisé** pour les autres étapes (serena, builds, …). |
| 5 | Revues et récaps **uniquement** en commentaire sur la **PR du dépôt produit** concerné (`target_repo`). **Pas** de commentaires sur / via `extra_repos`. |
| 6 | Max : **1 job/feature en parallèle**, puis un **Max global court** pour la cohérence d’ensemble. |
| 7 | Boucle **par feature** : un BLOCK verify renvoie **seulement cette feature au build** (jamais vera/serena). Les autres features **gardent leur PASS** si leurs ISC n’ont pas changé. État verify : toujours sur sa branche `verify/*`. |
| 8 | **ISA démo E2E** : petite ISA à **3 fonctionnalités**, créée via **ISATool** sur une **branche de test Antenly jamais fusionnée**. **Interdit** de toucher les vraies ISA (#40, #41, #50, #52, #53). |
| 9 | Branches `build/*` : **jamais** de suppression automatique. Un job/workflow **liste** celles **> 7 jours** dont la PR produit est **fusionnée** ; la suppression n’a lieu qu’après **OK Papa**. |
| 10 | `/human-tick` : commentaire sur la **PR produit** → wrapper local qui appelle lifeos-ci en **`workflow_call`**. **`workflow_dispatch`** = secours seulement. |

---

## Traitement point par point — revue opencode « PLAN À REVOIR »

| # | Point revue | Correction dans ce plan |
| --- | --- | --- |
| R1 | Branche d’état verify codée en dur `verify/$slug/$fslug/$IN_AGENT` ; conflit si `…/role-<run_id>` | **Réutiliser les noms existants** (`_agent-run.yml:410`, `:1607`). La grille parallèle est feature×rôle : chaque cellule a un `(fslug, role)` unique. Concurrency `_agent-run.yml:125` (repo+branch+job+feature) + un job name distinct par rôle empêchent deux écritures sur la même ref. **Pas** de suffixe `run_id` sur `verify/*` ; `fr-sign-verify.yml:100-104` continue de lire les noms fixes. |
| R2 | `gate`/`loop` globaux non adaptés (1 échec → relance tout depuis build) | Décision **7** : boucle **par feature** uniquement vers **build** ; vera/serena hors boucle. Adapter `fr-fullrun.yml:320-359` (gate) et `:361+` (loop) dans le lot C/B : un BLOCK verify d’une feature ne relance pas les features encore PASS (hash ISC inchangé). |
| R3 | Multi-dépôts (`extra_repos`) : « la branche PR » au singulier | Décision **5** : commentaires **seulement** sur la PR `target_repo`. `extra_repos` peut être checkout/buildé, **jamais** commenté. Helper : `gh pr list --head` sur le produit (`_agent-run.yml:1480-1481`). |
| R4 | `fr-completeness-pre.yml` absente | Hors grille parallèle. **Une** exécution de complétude/signature pré-chaîne reste unique (inchangée). Les lots ne la dupliquent pas. |
| R5 | `issue_comment` tourne sur la branche par défaut ; permissions ; injection ISC | Décision **10** : commentaire PR **produit** → `workflow_call` vers lifeos-ci ; `workflow_dispatch` en secours. Permissions : `pull-requests: write`, `contents: write` (`CI_TOKEN`). Parse ISC : `^ISC-[A-Za-z0-9._-]{1,64}$` ; corps `^/human-tick\b`. |
| R6 | `human-verify`, checkout cible, mapping ISC→feature non précisés | Après chaque tick : `ISATool.ts human-verify`. Checkout head SHA de la PR produit. Mapping ISC→feature via `isa-features.sh` (liste ISC par feature) pour le résumé preuve ; le tick reste **par ISC**, pas par feature. |
| R7 | Verify-only : PR produit peut ne pas exister | Avant tout `gh pr comment` : exiger une PR ouverte pour `head=branch` sur le dépôt produit ; sinon échec explicite (« crée/ouvre la PR d’abord ») — pas de commentaire orphelin. Aligné sur création draft au build (`:1477-1491`). |
| R8 | N Max concurrents peuvent écraser le carry / step close | Décision **6** : jobs Max **par feature** = revue seule (commentaire + verdict feature), **sans** signature carry globale. Puis **un** Max global court (séquentiel) signe / clôt la cohérence sur le SHA final. |
| R9 | Overlap fichiers ISA partiel ; TTL branches | Overlap : `isa-features.sh files` + Test Strategy. Décision **9** : **aucune** auto-delete de `build/*` ; listing seul des `build/*` **> 7 j** + PR produit fusionnée ; delete = **OK Papa**. |
| R10 | Tests CI `shellcheck` / `actionlint` / `run-all.sh` | Chaque lot ajoute tests shell + YAML valides ; critères d’acceptation exigent vert sur `ci.yml` (jobs scripts + gitleaks). |

**Verdict post-révision (R1–R10) :** R1 tranché (réemploi `verify/*`) ; R2 tranché en **intention** (boucle par feature) — le **mécanisme** est détaillé ci-dessous et dans le lot C (entrée `feature` sur `fr-fullrun`, plus un dispatch mono-feature).

### Compléments suite 2ᵉ revue opencode (résidus)

| Résidu | Correction plan |
| --- | --- |
| D3 API ISC-par-ISC absente (`FullRunSignBuild` = `--feature/--agents`) | **Cible figée** : signature **ISC par ISC** (texte, case, preuve, `[@sha]`, règle 2/12). **Transition** : lot B peut encore appeler `--feature/--agents` en attendant le **lot LifeOS** ISC-strict (dépendance explicite avant de retirer la transition). Pas de sign sur `build/…` intermédiaires. |
| D4 vera sans chemin cache aujourd’hui | `no_cache` seul est **inerte** sur vera (cache chargé seulement si `read_only_target && isa_path`, `_agent-run.yml:399`). Porte utile = flag explicite `reject_cache_hit` (échec si `model=cache` dans `oc-result`), branché sur vera/verify/max. Verify/max : `no_cache=true` **et** `reject_cache_hit`. |
| R2 `fr-fullrun` sans entrée `feature` | Lot **C** ajoute `feature` (string, défaut vide) à `fr-fullrun.yml` et un mode `only_feature` / dispatch `start_phase=build` + `feature=F…` pour le retry ; le `loop` global actuel (`:361+`) est remplacé ou court-circuité quand `feature` est posé. |
| R8 Max // sérialisé par concurrency `agent-{repo}-{branch}` | Jobs Max/**feature** : `read_only_target=true` (ou concurrency élargie type verify `:125`) + **persistance** du verdict (branche `verify/<isa>/<feature>/max` ou artifact + commentaire). Max **global** : seul job non-read-only / signature close, **après** la matrice. |
| `fr-sign-verify` = `workflow_dispatch` seul | Lot **C** : ajouter `workflow_call` miroir des inputs pour invocation depuis la matrice. |
| Commentaires `extra_repos` | Décision **5** : **uniquement** PR `target_repo`. Zéro commentaire sur extras. |
| R4 completeness | `fr-completeness-pre` reste un workflow **manuel/séparé**, non branché dans `fr-fullrun` ; les lots ne l’inventent pas dans la grille. |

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

### Conception (décisions 1, 5, 10)

1. **lifeos-ci** : `.github/workflows/isa-human-tick.yml` exposé surtout en **`workflow_call`** (+ `workflow_dispatch` **secours**).
2. **Dépôt produit** (ex. Antenly) : petit workflow `issue_comment` sur PR qui, si `/human-tick …` et auteur LordThiouk, appelle lifeos-ci via **`workflow_call`** (décision 10). Pas de `repository_dispatch` comme chemin principal.
3. Auteur / `triggering_actor` = `LordThiouk` sinon no-op.
4. Lister les candidats `[scope:human]` ouverts (**jamais** écrire ce marqueur).
5. Pour chaque ISC demandée valide : `human-tick` puis `human-verify` avec `ISA_STAMP_KEY` env-only ; evidence gabarit (PR#, SHA, run) ≥ 20 car.
6. Preuve + échecs **uniquement** en commentaire sur la **PR produit** (pas d’extra_repos) ; gitleaks ; push FF head ; concurrency `isa-human-tick-<repo>-<branch>`.
7. **Ne pas modifier** galass `isa-human-tick.yml` ; migration = lot M après preuve Antenly.

### Fichiers (lot A)

- `.github/workflows/isa-human-tick.yml` (lifeos-ci, `workflow_call` + dispatch secours)
- Wrapper produit (Antenly-ci ou antenly) : commentaire PR → `uses: LordThiouk/lifeos-ci/.github/workflows/isa-human-tick.yml@…`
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

Sur l’**ISA démo 3 features** (décision 8, branche test jamais mergée, **hors** ISA #40/#41/#50/#52/#53) + PR ouverte : poster `/human-tick ISC-…` (case human) → coche + preuve via `workflow_call` ; ISC non-human → refus ; non-LordThiouk → no-op.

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
6. **Après** merge-back réussi uniquement : signature sur le **SHA final**. **Cible** = **ISC par ISC** (texte, case, preuve, `[@sha]`, règle 2/12). **Transition** autorisée : API `--feature/--agents` jusqu’au **lot LifeOS** ISC-strict. Pas de sign sur `build/…` intermédiaires ; pas de `sign_carry_step` mid-flight.
7. Si une feature revient du verify (décision 7) : **re-build cette feature seule** (nouvelle coupe au SHA courant de la PR), sans vera/serena.
8. **Rétention `build/*`** (décision 9) : **jamais** de delete auto. Job périodique / manuel : **liste** les `build/*` âgées **> 7 jours** dont la PR produit est **fusionnée** ; suppression seulement après **OK Papa**.

**Note (lot B seulement) :** prévoir un **prompt de build dédié aux reprises** (retry feature après BLOCK verify, distinct du prompt FullRun initial). Le **build par fonctionnalité** doit être **accessible depuis `main`** (déclenchement / orchestration lifeos-ci sur `main`, sans dépendre d’une branche plan éphémère).

### Fichiers (lot B)

- `.github/workflows/fr-build-parallel.yml` (disponible depuis **`main`** une fois mergé)
- Prompt build **reprises** (chemin `prompts:` dédié, distinct du prompt build nominal)
- `opencode/feature-overlap.sh`
- `fr-build-*.yml` : propager entrée `feature` vers `_agent-run` ; `fr-fullrun.yml` appelle la grille
- Pendant jobs `build/…` : **pas** de `sign_carry_step` **et** **pas** de `pr_for` ; sign + commentaires uniquement sur la branche / PR **produit** après regroupement
- Helper signature post-merge : transition `--feature` ; lot LifeOS ultérieur pour ISC-strict (texte/case/preuve/@sha)
- Workflow/job **listing** `build/*` stale (>7 j + PR mergée) — **sans** delete
- Tests overlap, conflit merge, max-parallel, pas de sign/`pr_for` avant regroupement, pas d’auto-delete

### Risques

- Tant que le lot LifeOS ISC-strict n’existe pas, la transition `--feature` ne couvre pas la règle 2/12 au sens strict → critère d’acceptation B « cible » vs « transition » documenté.
- Annotations fichiers ISA incomplètes → faux //.

### Critères d’acceptation

- Même SHA parent pour toutes les `build/…` d’un run.
- Overlap fichiers → jamais //.
- `max-parallel` défaut 3, respecté ; timeout 28.
- Aucune signature avant regroupement ; après : SHA = HEAD PR ; transition feature OK, cible ISC-par-ISC via lot LifeOS.
- Conflit merge-back → rouge + commentaire **produit seul** ; pas de force-push.
- Aucune suppression auto de `build/*` ; listing >7 j + PR mergée disponible.
- Chemin FullRun séquentiel actuel non régressé (flag / `only`).

### E2E Antenly (lot B)

ISA démo **3 features** (décision 8) : grille → merge-back → signature post-merge sur SHA final ; relance d’une feature ne rejoue pas vera ; `build/*` toujours présentes après succès.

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
4. Commentaire **complet** par cellule + **récap tableau** **uniquement** sur la PR **produit** (`target_repo` ; **jamais** `extra_repos`). PR doit exister.
5. Feature PASS ⇔ 3 rôles PASS au hash courant → alors `fr-sign-verify` pour cette feature (transition) ; cible finale alignée décision 3 / lot LifeOS.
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

ISA démo 3 features : forcer BLOCK sur F1 (un rôle) → seul F1 repart en build ; F2/F3 PASS conservés ; commentaires **seulement** sur la PR Antenly produit ; aucun `model=cache` ; aucun commentaire sur un extra.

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
3. Chaque job : revue complète en commentaire **uniquement** sur la PR **produit** ; **pas** de signature carry globale ; **pas** de commentaire `extra_repos`.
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
| **Demo** | Créer ISA 3 features via ISATool sur branche test Antenly **jamais mergée** ; ne pas toucher ISA #40/#41/#50/#52/#53 | — | **0** (prérequis E2E) |
| **A** | `/human-tick` lifeos-ci (`workflow_call`) + wrapper commentaire PR produit ; dispatch secours ; preuve PR produit | Demo utile pour E2E | **1** |
| **Porte cache** (A′ / début C) | `no_cache` + `reject_cache_hit` vera/verify/max | Peut merger avant C | **1b** |
| **C** | Grille verify feature×3 ; commentaires produit seul ; boucle feature→build ; `workflow_call` sign-verify | Porte cache ; `verify/*` | **2** |
| **D** | Max/feature // + Max global court ; commentaires produit seul | C | **3** |
| **B** | Grille build ; merge-back ; sign post-merge (transition `--feature`, cible ISC) ; listing `build/*` >7 j sans delete | Testable seul ; boucle C utile | **4** |
| **L** (LifeOS) | Signature **ISC par ISC** (texte, case, preuve, @sha) remplaçant la transition `--feature` | Avant de retirer la transition B | **Avant fin B / après B transition** |
| **M** (plus tard) | Migrer / retirer galass `isa-human-tick` | Preuve A sur Antenly | **Après** |

Chaque lot : PR séparée possible ; E2E sur l’ISA démo seulement ; `shellcheck` / `actionlint` / tests verts.

---

## Synthèse écarts (après décisions)

| Volet | Déjà là | Manque (lots) |
| --- | --- | --- |
| A | ISATool human-* ; galass dispatch (conservé) | lifeos-ci `workflow_call` + wrapper commentaire PR produit ; dispatch secours |
| B | Builds par rôle ; concurrency ; isa-features | Grille feature ; `build/…` ; merge-back ; sign après (transition→LifeOS) ; listing >7 j sans delete |
| C | feature, read-only, verify/*, no_cache optionnel, sign-verify | Matrix // ; no_cache+rejet ; commentaires produit seul ; boucle feature |
| D | max + feature input | Matrix Max ; Max global ; commentaires produit seul |
| Transversal | — | Porte cache vera/verify/max ; ISA démo 3 features ; lot LifeOS ISC-strict |

---

## Ce qui n’est plus ouvert (tranché)

| Sujet | Décision |
| --- | --- |
| Signature ISC vs feature | **Cible ISC par ISC** (2/12) ; `--feature` = transition jusqu’au lot LifeOS |
| ISA E2E | Petite ISA **3 features** via ISATool, branche test Antenly **jamais mergée** ; pas les ISA #40/#41/#50/#52/#53 |
| `build/*` | **Jamais** auto-delete ; listing >7 j + PR mergée ; delete = OK Papa |
| Déclencheur `/human-tick` | Commentaire PR produit → **`workflow_call`** lifeos-ci ; **`workflow_dispatch`** secours |
| Commentaires / `extra_repos` | **Uniquement** PR produit concernée |

## Encore ouvert (non bloquant plan)

1. **Chemin exact** de l’ISA démo une fois créée (`isa_path` + nom de branche test).
2. **Troncature** commentaires : seuil avant artifact (ex. 60 k).
3. **Calendrier** du lot LifeOS ISC-strict vs durée de la transition `--feature`.

---

## Hors scope de cette PR (document seul)

- Aucune modification de workflow YAML exécutable.
- Aucun merge, aucun push sur `main`.
- Aucun paramètre `model` imposé.
- Aucun secret affiché.
- Aucune modification de `galass-ci` `isa-human-tick.yml`.
- Aucune écriture sur les vraies ISA Antenly (#40, #41, #50, #52, #53).
