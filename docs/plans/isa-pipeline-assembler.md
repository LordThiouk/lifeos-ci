# Plan — assembleur ISA (`isa-pipeline`)

**Statut :** plan seulement (aucun workflow modifié dans cette PR).  
**Base :** `origin/main` @ `3502818` (= merge #91).  
**Appui :** plan parallèle #84 `docs/plans/agent-run-parallel.md` (PR ouverte, **non** sur main) — **ne pas le remplacer** ; ce document assemble les briques déjà livrées (#85–#91 + vera/serena/close/ISATool).  
**Objectif :** un routeur déterministe (bash pur, 0 LLM, 0 quota) qui enchaîne vera → serena → build-parallel → verify-parallel → max-parallel → max-global → pause-human → close-prep, avec reprise humaine et tableau de bord PR unique.

Interdits figés : jamais `main`/`master`, jamais merge auto, jamais push main, jamais param `model` imposé, jamais secret affiché, jamais toucher les vraies ISA.

### Décisions Papa verrouillées (2026-12-11)

| # | Décision |
| --- | --- |
| D1 | `max_parallel` défaut = **2** (entrée réglable). |
| D2 | Tableau de bord = **un** commentaire mis à jour **en place**, avec **liens** vers les revues ; **n’absorbe jamais** les revues complètes (`post-cell` / `post-recap` restent). **P5 hors périmètre**. |
| D3 | Réveil depuis `isa-human-tick` en **opt-in** : input `wake_pipeline` défaut **`false`** ; le dash fournit le lien / dispatch avec `wake_pipeline=true` quand une reprise est voulue. |
| D4 | `close-prep` **100 % déterministe, sans LLM** (bash + helpers existants ; pas d’appel agent opencode / pas de `fr-close-max` LLM). |
| D5 | E2E sur **nouvelle** ISA démo antenly : `MEMORY/WORK/2026-12-11-pipeline-demo/ISA.md`, créée via **ISATool**, branche jetable **jamais fusionnée** (antenly#97 human-tick reste référence HT séparée ; ne pas y écrire). |
| D6 | Timeouts / reprises propres (verrouillés) : early-exit ; idle watchdog **4 min** ; soft-timeout **23 min** (marge 5 sur 28) → DONE ou PARTIAL ; reprise PARTIAL max **2**/cellule puis pause+alerte. Détail § « Gestion des timeouts… ». |

---

## 0. Inventaire exact sur `main` (fichier:ligne) — réutiliser, ne rien dupliquer

Références = `LordThiouk/lifeos-ci` @ `3502818` sauf mention contraire.

### #85 — human-tick

| Élément | Où |
| --- | --- |
| Workflow `workflow_call` + `workflow_dispatch` | `.github/workflows/isa-human-tick.yml:1`, `:15-52` (dispatch), `:53-97` (call + outputs `status`/`head_sha`) |
| Concurrency | `:103-105` — `isa-human-tick-${{ target_repo }}-${{ branch }}` |
| Garde acteur LordThiouk | `:116-118` |
| Appel helper + ISATool | `:191-208` (`human-tick-pr.sh`, `LIFEOS/TOOLS/ISATool.ts`) |
| Helper parse/tick/preuve | `opencode/human-tick-pr.sh:2-21` (API), `:43` authorize, `:58-82` parse-comment, `:85` candidates, `:112` evidence, `:136` tick, `:170` `cmd_comment_body` |
| Template caller produit | `docs/templates/product-isa-human-tick-caller.yml:13-93` (`issue_comment` → `uses: …/isa-human-tick.yml@main`) |
| Tests | `opencode/tests/human-tick-pr-test.sh:1-204` ; fixture `opencode/tests/fixtures/human-tick-isatool/ISATool.ts:66-134` (`human-tick` / `human-verify`) |
| Démo HT (hors assembleur) | antenly#97 — preuve `/human-tick` ; **ne pas y écrire** pour E2E pipeline (D5 = nouvelle ISA) |

### #86 — porte cache `reject_cache_hit`

| Élément | Où |
| --- | --- |
| Script porte | `opencode/reject-cache-hit.sh:2-10` (API), `:54-58` BLOCK vide/inconnu/`model=cache` |
| Input `_agent-run` | `.github/workflows/_agent-run.yml:54` (`reject_cache_hit`) |
| Env + purge cache | `:157`, `:445-459` |
| Gate post-opencode | `:1369-1390` appelle `reject-cache-hit.sh` |
| Forcé vera | `.github/workflows/fr-plan-vera.yml:151-152` (`no_cache` + `reject_cache_hit: true`) |
| Forcé verify-parallel | `.github/workflows/fr-verify-parallel.yml:232-234` |
| Forcé max / close | `.github/workflows/fr-max-parallel.yml` (no_cache+reject) ; `fr-close-max.yml:180` |
| Tests | `opencode/tests/reject-cache-hit-test.sh:1-172` |

### #88 — `models.txt`

| Élément | Où |
| --- | --- |
| Chaîne gratuite (ordre) | `models.txt:10-20` (défaut `deepseek-v4.1-flash-free`) |
| Install runner | `_agent-run.yml:194` → `/usr/share/opencode/models.txt` |
| Validation / bascule | `_agent-run.yml:278-293`, `:1062-1219` via `opencode/quota.sh` (`list`/`validate`/`next`) |
| Sonde CI | `.github/workflows/inventory-opencode-free-models.yml:1-228` |
| **Règle assembleur** | jamais `-f model` ; laisser l’ordre `models.txt` |

### #89 — verify 3×3 (feature × 3 rôles)

| Élément | Où |
| --- | --- |
| Workflow grille | `.github/workflows/fr-verify-parallel.yml:1-8`, `:72+` `workflow_call`, `:47-57`/` :99-109` `max_parallel` + `timeout_minutes` |
| Planificateur | `opencode/verify-parallel-plan.sh:2-20` (`matrix`, `feature-verdict`, `blocked-features`, `recap-table`) |
| Matrice → `_agent-run` | `fr-verify-parallel.yml:213-234` (`reject_cache_hit: true`) |
| Outputs collect | `:244-247` (`status`, `blocked_features`, `pass_features`) |
| Commentaires cellules/récap | `opencode/pr-review-comment.sh:1-17` (`post-cell`, `post-recap`, `find-pr`, `truncate`) — **aujourd’hui POST only** (pas d’upsert) |
| Tests | `opencode/tests/verify-parallel-plan-test.sh` |
| Branchement FullRun | `fr-fullrun.yml:259` (`only=verify-parallel` / phase) |

### #90 — max parallèle + max global

| Élément | Où |
| --- | --- |
| Workflow | `.github/workflows/fr-max-parallel.yml:1-8`, `:83+` `workflow_call`, `:48-58`/` :110-120` `max_parallel` + `timeout_minutes` |
| Planificateur | `opencode/max-parallel-plan.sh:1-30` (`matrix`, `feature-verdict`, `all-pass`, `blocked-features`, `recap-table`) |
| Branches état | commentaire `:29` — `max/<isa>/<feature>` ; Max global après `all-pass=yes` |
| Retry BLOCK → build mono-feature | en-tête `:8` + jobs retry du workflow (jamais vera) |
| Branchement FullRun | `fr-fullrun.yml:379-405` (`only=max-parallel`) |
| Tests | `opencode/tests/max-parallel-plan-test.sh` |

### #91 — build multi-branches

| Élément | Où |
| --- | --- |
| Orchestrateur | `.github/workflows/fr-build-parallel.yml:1-10`, `:73+` `workflow_call`, timeout défaut 28 / `max_parallel` |
| Cellule 4 agents | `.github/workflows/fr-build-feature.yml:1-146` → `_agent-run` × aditi-ui/engineer/anvil/forge-code |
| Plan / vagues | `opencode/build-parallel-plan.sh:1-25` (`matrix`, `wave-matrix`, `branch-name`, `agents`) |
| Overlap fichiers | `opencode/feature-overlap.sh` (vagues sérialisées) |
| Merge-back | `opencode/build-merge-back.sh` (refuse `--force`, exit 10 conflit) |
| Sign post-merge ISC | `opencode/build-sign-post-merge.sh` (SHA final branche PR) |
| Listing stale `build/*` | `.github/workflows/list-stale-build-branches.yml` + `opencode/list-stale-build-branches.sh` (listing seul, delete = OK Papa) |
| Prompt reprise | `prompts/brick-build-retry.md:1-24` |
| Tests | `opencode/tests/build-parallel-plan-test.sh`, `build-parallel-e2e-harness-test.sh` |
| Branchement FullRun | `fr-fullrun.yml:233-242` (`timeout_minutes: "28"`) |

### vera / serena / close / ISATool

| Brique | Où |
| --- | --- |
| Vera | `.github/workflows/fr-plan-vera.yml:1-174` — `agent: vera` `:140`, `reject_cache_hit: true` `:152`, `workflow_call` + `_next` si `chain` |
| Serena | `.github/workflows/fr-plan-serena.yml:1-176` — `agent` serena, **sans** `reject_cache_hit` (cache autorisé, décision #84-4) |
| Close-max | `.github/workflows/fr-close-max.yml:1-202` — `reject_cache_hit: true` `:180` ; prompt `prompts/brick-close-max.md` |
| ISATool (réel) | checkout lifeos `LIFEOS/TOOLS/ISATool.ts` via `_agent-run.yml:625-706` (clé `ISA_STAMP_KEY` 0600) et human-tick `:176-208` |
| ISATool (fixture) | `opencode/tests/fixtures/human-tick-isatool/ISATool.ts:66-134` |
| Découpe features/ISC | `opencode/isa-features.sh:1-20` (`list`/`extract`/`files`/`evidence`/`hash`/`changed`/`filter`) — **lecture seule** |
| Socle agent | `_agent-run.yml:1-1862` — concurrency `:139-141`, timeout opencode `:1015-1018`, rc 124 → `timeout` `:1228-1230`, quota → stop propre `:1214-1219`/` :1828-1833` |
| Chaîne legacy | `_next.yml:1-211` (table agents, stop sur `quota`) ; `fr-fullrun.yml:101-104` appelle briques avec `chain: false` |

### Existant qui n’est **pas** l’assembleur

| Élément | Rôle vs assembleur |
| --- | --- |
| `fr-fullrun.yml:105-405` | Assembleur **legacy** needs/gate/loop ; conserve pour `only=` / manuels ; **ne pas dupliquer** sa logique dans le routeur |
| `fr-fullrun.yml:411-561` gate/loop | Retry global / mono-feature ; l’assembleur **réutilise** la sémantique (max 2 essais BLOCK → pause) via routeur, sans recopier le YAML |
| `pipeline.yml` / `opencode-fullrun.yml` | Hors périmètre assembleur ISA |

---

## 1. Architecture cible (vérifiable)

```
                    ┌─────────────────────────────────────────┐
                    │  isa-pipeline.yml (nouveau, lots P*)     │
                    │  concurrency: isa-pipe-<repo>-<branch>-  │
                    │               <isa_slug>                 │
                    └───────────────┬─────────────────────────┘
                                    │
                    ┌───────────────▼─────────────────────────┐
                    │  opencode/isa-pipeline-router.sh (bash)  │
                    │  0 LLM · lit ISA + signatures + branches │
                    │  → UNE étape parmi :                     │
                    │  vera | serena | build-parallel |        │
                    │  verify-parallel | max-parallel |        │
                    │  max-global | pause-human | close-prep   │
                    └───────────────┬─────────────────────────┘
                                    │ dispatch / workflow_call
          ┌─────────┬─────────┬─────┴──────┬──────────┬──────────────┐
          ▼         ▼         ▼            ▼          ▼              ▼
     fr-plan-    fr-plan-  fr-build-   fr-verify-  fr-max-    close-prep
     vera.yml    serena    parallel    parallel    parallel   (bash, 0 LLM)
                 .yml      .yml        .yml        .yml
                          (+ feature) (+ #89)   (+ max-global)
```

**Règle d’or :** l’assembleur **appelle** les workflows/scripts ci-dessus ; il n’en réimplémente aucun (pas de seconde grille verify, pas de second human-tick, pas de second `models.txt`).

---

## A. Routeur déterministe (bash pur)

### Entrées

- `target_repo`, `branch` (≠ main/master), `isa_path`, `pr_number` (ou résolution `pr-review-comment.sh find-pr`)
- checkout produit @ HEAD branche + lifeos (ISATool lecture) + lifeos-ci tools figés
- état optionnel artifact/`isa-pipeline-state.json` (tentatives BLOCK par feature, dernière étape, run ids)

### Lectures (déterministes)

1. **ISA** via `isa-features.sh list` + parse cases `- [ ]` / `- [x]` + marqueurs `[scope:human]` (`human-tick-pr.sh candidates` en lecture).
2. **Signatures ISC** : preuves `[@sha]` / carry post-merge (`build-sign-post-merge` / preflight existants) — une ISC n’est « build-signée » que si empreinte à jour sur le SHA courant.
3. **Branches / revues** :
   - `build/<isa>/<feature>-*` (listing, pas delete)
   - `verify/<isa>/<feature>/<role>` (état #89 / `_agent-run`)
   - `max/<isa>/<feature>` (#90)
4. **Commentaires / dash** : marqueur HTML du tableau de bord (voir D) pour reprise idempotente.

### Table de décision (priorité stricte, première match gagne)

| # | Condition | Prochaine étape |
| --- | --- | --- |
| 1 | ISA absente / illisible / branche interdite | `error` (stop + alerte PR) |
| 2 | Pipeline déjà en `close-prep` terminé (ISA 100 % + récap) | `done` (no-op) |
| 2b | Cellule en **PARTIAL** avec moins de 2 reprises déjà consommées (D6) | **reprise** de **cette** cellule seulement (run frais) |
| 2c | Cellule PARTIAL avec reprises ≥ 2 | `pause-human` + alerte PR |
| 3 | ISC `[scope:human]` ouvertes **et** étapes auto en amont OK pour ces ISC | `pause-human` |
| 4 | Vera non faite / non PASS (porte cache #86) au HEAD courant (carry/preflight / état agent — pas un SHA figé antérieur) | `vera` |
| 5 | Serena non faite / non PASS après vera OK (même critère HEAD courant) | `serena` |
| 6 | Features sans build signé à jour (hash ISC changé ou pas de sign post-merge) | `build-parallel` (évent. sous-ensemble features) |
| 7 | Features build OK sans verify 3/3 PASS au hash courant | `verify-parallel` |
| 8 | Verify PASS, Max/feature manquant ou BLOCK | `max-parallel` |
| 9 | Tous Max/feature PASS (`max-parallel-plan.sh all-pass`) et Max global pas encore PASS | `max-global` |
| 10 | Tout auto PASS, plus de human ouvert, ISA 100 % | `close-prep` |
| 11 | Sinon | `pause-human` ou `error` explicite |

Zéro appel opencode dans le routeur. Sortie machine : une ligne `next_step=…` + JSON features ciblées + raisons (pour le dash).

### Invocation des briques (réemploi strict)

| Étape | Appel |
| --- | --- |
| `vera` | `workflow_call`/`dispatch` `fr-plan-vera.yml` — `timeout_minutes=28`, **sans** `model`, `reject_cache_hit` déjà forcé, `chain=false` |
| `serena` | `fr-plan-serena.yml` — idem timeout 28, sans model, `chain=false` |
| `build-parallel` | `fr-build-parallel.yml` — `timeout_minutes=28`, `max_parallel` entrée assembleur (**défaut 2**, réglable — D1), features filtrées |
| `verify-parallel` | `fr-verify-parallel.yml` — idem, porte cache déjà on |
| `max-parallel` | `fr-max-parallel.yml` avec `run_global=false` si étape dédiée max-feature ; puis |
| `max-global` | même workflow `run_global=true` **ou** job global déjà prévu dans #90 — **ne pas** inventer un 3ᵉ Max |
| `pause-human` | met à jour dash + stop (attente `/human-tick` ; wake opt-in D3) |
| `close-prep` | récap/clôture **déterministe sans LLM** (D4) — dash `DONE`, stop ; **sans** merge |

---

## B. Chaînage auto + reprise humaine

### Fin d’étape verte → relance `isa-pipeline.yml`

1. Job `advance` (lifeos-ci) : si `status=ok` / grille PASS et `next_step≠pause-human|done|error` :
2. `gh workflow run isa-pipeline.yml --repo LordThiouk/lifeos-ci --ref <ref lifeos-ci>` avec les **mêmes** inputs (`target_repo`, `branch`, `isa_path`, `job_name`, `max_parallel`, `timeout_minutes=28`, **pas** de `model`).
3. Auth : secret `CI_TOKEN` (déjà utilisé par `_next.yml:93`, `fr-fullrun` loop).  
4. **0 minute** facturée sur le dépôt **produit** pour le routeur / dispatch (tout tourne dans lifeos-ci) — aligné démo antenly#97 (jobs lifeos-ci only).

### Fin `isa-human-tick.yml` réussie → réveil

| Hook | Conception |
| --- | --- |
| Aujourd’hui | `isa-human-tick.yml` s’arrête après preuve PR (`outputs.status=ok`) — **pas** de wake pipeline |
| Lot P2+ (D3) | Input `wake_pipeline` (**défaut `false`**). Après `status=ok`, step wake **seulement si** `wake_pipeline=true` → `gh workflow run isa-pipeline.yml` (CI_TOKEN). Le dash expose le lien / paramètres avec `wake_pipeline=true` pour la reprise humaine. **Pas** de wake automatique sur marker seul. |
| Caller produit | `docs/templates/product-isa-human-tick-caller.yml` reste le déclencheur `/human-tick` ; **ne pas** modifier galass |

Reprise = le routeur relit l’ISA (ISC cochées) et choisit la **seule** prochaine étape (souvent `verify-parallel` / `max-parallel` / `close-prep`), jamais un FullRun depuis vera.

---

## C. Boucles / garde-fous (modèles gratuits)

| Garde-fou | Comportement |
| --- | --- |
| Concurrence | `concurrency.group: isa-pipe-${target_repo}-${branch}-${isa_slug}` + `cancel-in-progress: false` ; réutilise aussi les groupes existants human-tick (`isa-human-tick.yml:104`) et `_agent-run` (`:139-141`) |
| Timeout | `timeout_minutes=28` sur **toutes** les cellules opencode ; politique fine = § timeouts (soft 23 / idle 4 / early-exit) — le hard 124 reste filet de sécurité |
| `max_parallel` | entrée réglable, **défaut 2** (D1) ; propagée telle quelle aux grilles #89/#90/#91 |
| Pas de `model` | omit input ; bascule = `models.txt` + `quota.sh` (aussi via idle watchdog) |
| BLOCK verify/max | **uniquement** rebuild mono-feature (`fr-fullrun` `feature=` / retry #89-#90) ; **jamais** vera/serena ; autres features gardent PASS si hash ISC inchangé |
| Essais BLOCK | max **2** tentatives build→verify/max pour une feature ; puis `pause-human` + alerte dash/PR |
| PARTIAL (soft) | CI non rouge ; **jamais** PASS ; **aucune** ISC cochée sans preuve ; reprise plafonnée (max 2/cellule) — § timeouts |
| exit **124** (timeout dur) | status `timeout` (`_agent-run.yml:1228-1230`) → **stop propre**, cellule exacte sur PR ; **ne pas** confondre avec PARTIAL soft ; pas de relance auto aveugle |
| exit **137** / OOM | traiter comme stop propre (même politique 124) |
| quota / limit | status `quota` (`:1214-1219`, `:1828-1833`) → stop, pas de `_next`, pas de re-dispatch assembleur |
| Reprise après stop | PARTIAL → routeur (D6) ; sinon manuelle / wake human-tick opt-in ; ne rejoue **que** le morceau manquant |

---

## Gestion des timeouts et reprises propres (D6 — verrouillé)

Politique **wrapper** autour d’opencode (réemploi / extension de `_agent-run` + chiens de garde existants type `autostop-watch` / silence). Objectif : finir **proprement** avant le hard-kill GHA, garder du travail utile, et laisser le routeur reprendre sans faux PASS.

Pour `timeout_minutes=28` (défaut assembleur) :

| Mécanisme | Règle |
| --- | --- |
| **1. Early-exit** | Dès que le **livrable attendu** est **complet et valide** (ex. verdict verify/max complet ; ou build+tests finis selon l’agent), le wrapper **coupe opencode immédiatement** et termine en **succès** (`exit 0` / status harnais `ok` + livrable PASS). Pas d’attente jusqu’à 28. |
| **2. Chien de garde silence (idle = 4 min)** | **4 minutes** sans écriture dans le log opencode → kill du modèle bloqué, puis **bascule** sur le modèle suivant de `models.txt` (via `quota.sh next`), **dans la limite du temps restant** avant soft-timeout. Pas de param `model` imposé. |
| **3. Soft-timeout à 23 min** | À **T−5 min** (23 min si plafond 28) : arrêt **propre** (pas 124/137). Si livrable complet/valide → statut cellule **DONE** (succès). Si incomplet **mais** le modèle travaillait encore → **checkpoint** / sauvegarde sur la **branche de travail** (FF, jamais main), fin propre **PARTIAL** : job CI **non rouge**, mais **JAMAIS** considéré PASS et **aucune ISC cochée** sans preuve. |
| **4. Reprise plafonnée** | Le **routeur** reprend un statut **PARTIAL** sur un **run frais** (même cellule / feature / rôle). Max **2** reprises PARTIAL par cellule ; au-delà → `pause-human` + **alerte** sur la PR (dash + lien cellule). Compteur persisté dans l’état pipeline / dash. |

### Statuts cellule (assembleur)

| Statut | CI job | Compte comme PASS ? | ISC cochées ? | Suite routeur |
| --- | --- | --- | --- | --- |
| DONE / PASS | vert | oui | seulement avec preuves/signatures déjà valides | avance |
| PARTIAL | vert (non rouge) | **non** | **non** | reprise ≤2 puis pause |
| BLOCK / FAIL | rouge ou gate | non | non | retry build mono-feature ≤2 |
| TIMEOUT (124) / QUOTA / 137 | rouge ou stop | non | non | stop ; pas de relance auto |

### Interaction avec l’existant

- Soft-timeout **avant** le `timeout-minutes` GHA / plafond interne (`_agent-run.yml:1015-1018`) pour éviter le 124 quand c’est évitable.
- Idle 4 min s’aligne sur l’esprit autostop/silence déjà présent ; la valeur **4 min** est la règle assembleur (D6), à figer dans le wrapper P2.
- Early-exit s’appuie sur détection livrable (`task_done` / preuves / critères agent) — coupe dès validité, comme l’autostop actuel mais **dès complet**, pas seulement après grâce post-`task_done`.

---

## D. Tableau de bord unique PR produit

### Existant

- `pr-review-comment.sh` poste **un nouveau** commentaire par cellule / récap (`post_issue_comment` POST only `:35-41`).
- human-tick poste aussi des commentaires par ISC.

### Cible assembleur (D2)

1. **Un** commentaire PR produit, identifié par marqueur HTML stable ex. `<!-- isa-pipeline-dashboard:v1:${isa_slug} -->`.
2. Extension minimale du helper (lot P1) : `upsert-dashboard --repo --pr --marker --body-file` = find comment by marker → PATCH, sinon POST.  
   Réutilise `truncate` (`:64-83`) et `find-pr` (`:43-61`). **Interdit** commenter `extra_repos` (décision #84-5).
3. Contenu dash (mis à jour **en place** à chaque advance) :
   - étape courante / prochaine
   - matrice features × (build / verify3 / max) PASS|BLOCK|PARTIAL|PENDING|TIMEOUT|QUOTA|DONE
   - essais restants (BLOCK **et** reprises PARTIAL / cellule)
   - ISC human ouvertes + lien `/human-tick`
   - **liens** vers les commentaires de revue complets (`post-cell` / `post-recap` #89/#90) et runs lifeos-ci
   - lien de reprise avec `wake_pipeline=true` (D3) quand `pause-human`
   - SHA figé
4. **Ne jamais absorber** les revues complètes dans le dash (D2). `post-cell` / `post-recap` restent des commentaires séparés ; le dash ne fait que les **lier**. **P5 hors périmètre.**

---

## E. `close-prep` (D4 — sans LLM)

| Règle | Détail |
| --- | --- |
| Préconditions | routeur : ISA 100 % (toutes ISC `[x]` + signatures cohérentes) ; Max global PASS ; plus de `[scope:human]` ouvert |
| Action | **bash pur** : vérifier complétude via `isa-features.sh` / signatures / états ; écrire récap markdown déterministe ; upsert dash → `DONE`. **Aucun** opencode, **aucun** `fr-close-max` LLM |
| Stop | **aucun** merge, **aucun** push `main`/`master`, **aucune** suppression `build/*` |
| Sortie | commentaire dash final + `next_step=done` ; nouveaux dispatches no-op |

---

## F. Lots incrémentaux (P1–P4) — PR séparées

Chaque lot = **PR séparée** (livrable indépendamment reviewable), mais **incrémental** en code (P2+ s’appuie sur le squelette P1). Critères testables. E2E sur **nouvelle** ISA démo (D5) : `MEMORY/WORK/2026-12-11-pipeline-demo/ISA.md` (ISATool, branche jetable jamais fusionnée) — **pas** les vraies ISA (#40/#41/#50/#52/#53) ; antenly#97 HT reste hors écriture.

### P1 — Routeur + skeleton `isa-pipeline.yml`

| | |
| --- | --- |
| **Fichiers** | `opencode/isa-pipeline-router.sh` (nouveau) ; `opencode/tests/isa-pipeline-router-test.sh` ; `.github/workflows/isa-pipeline.yml` (dispatch+call, job route → echo décision ; **stubs** d’appel ou dry-run) ; `opencode/pr-review-comment.sh` + `upsert-dashboard` (dash liens seulement) |
| **Réutilise** | `isa-features.sh`, `human-tick-pr.sh candidates`, `verify/max/build-*-plan.sh` en lecture |
| **Acceptation** | tests fixture ISA 3 features : table de décision A vérifiée ; concurrency group posé ; `max_parallel` défaut 2 ; 0 LLM ; CI scripts+gitleaks verts ; gitleaks local OK |
| **E2E démo** | dry-run routeur en lecture sur `MEMORY/WORK/2026-12-11-pipeline-demo/ISA.md` (ou fixture locale miroir) ; aucun tick réel requis |

### P2 — Wrapper timeouts/reprises + chaînage + wake opt-in

Lot **wrapper** (D6) **et** chaînage : livrer les 4 mécanismes timeouts **avant** / avec le chaînage auto.

| | |
| --- | --- |
| **Fichiers** | wrapper opencode / `_agent-run` (early-exit, idle **4 min**, soft-timeout **23**/28, checkpoint PARTIAL) ; tests dédiés ; `isa-pipeline.yml` (advance dispatch CI_TOKEN + reprise PARTIAL) ; delta minimal `isa-human-tick.yml` (`wake_pipeline` défaut `false`) ; compteur reprises/cellule |
| **Réutilise** | `models.txt` + `quota.sh next` ; patterns autostop/silence ; `_next.yml:91+` / `fr-fullrun.yml:475-544` (dispatch sans model) ; push FF branche travail (jamais main) |
| **Acceptation** | (a) early-exit → exit 0 dès livrable valide ; (b) idle 4 min → bascule modèle suivant si temps restant ; (c) soft 23 min + livrable complet → DONE ; incomplet actif → PARTIAL, CI non rouge, **pas** PASS, **0** ISC sans preuve, checkpoint sur branche travail ; (d) routeur reprend PARTIAL max **2**/cellule puis pause+alerte ; (e) chaînage : fin verte → re-dispatch ; `wake_pipeline=false` → pas de wake ; `true` → wake ; 124/quota → pas de wake ; 0 min produit |
| **E2E démo** | pipeline dry + simulation idle/soft (harness) ; dash liens sur branche jetable pipeline-demo |

### P3 — Branchement briques réelles (vera→…→max)

| | |
| --- | --- |
| **Fichiers** | `isa-pipeline.yml` jobs `uses:` vers `fr-plan-vera`, `fr-plan-serena`, `fr-build-parallel`, `fr-verify-parallel`, `fr-max-parallel` ; **aucun** fork de ces YAML |
| **Acceptation** | une passe démo : vera→serena→build→verify avec `timeout_minutes=28`, `max_parallel=2`, sans model ; BLOCK feature → ≤2 retries puis pause ; dash à jour avec liens (revues non absorbées) |
| **E2E démo** | ISA `MEMORY/WORK/2026-12-11-pipeline-demo/ISA.md` sur branche jetable jamais fusionnée |

### P4 — close-prep déterministe + politique stop 124/137/limit

| | |
| --- | --- |
| **Fichiers** | script/job `close-prep` bash (récap + dash DONE) ; **pas** de branchement LLM `fr-close-max` ; doc runbook stop/reprise ; tests routeur `done` |
| **Acceptation** | close-prep seulement si 100 % ; 0 appel opencode ; simulation timeout → stop + cellule ; pas de merge |
| **E2E démo** | close-prep sur ISA pipeline-demo **complétée** (branche jetable) |

### Hors périmètre / rappels

- **P5** (unifier / absorber revues dans le dash) — **hors périmètre** (D2).
- Lot LifeOS ISC-strict (retirer transition `--feature/--agents`) — dépendance amont signature.
- Migration galass `isa-human-tick` — **interdite** tant que preuve Antenly insuffisante.
- Delete `build/*` — listing #91 only ; delete = OK Papa.

---

## Relation avec #84 / `fr-fullrun`

| Artefact | Rôle |
| --- | --- |
| #84 `agent-run-parallel.md` | Spec des grilles A′/B/C/D — **conservée** |
| `fr-fullrun.yml` | Assemblage needs historique + `only=` debug — **conservé** |
| `isa-pipeline.yml` (nouveau) | Assembleur **événementiel** à une étape + reprise ; chemin nominal ISA longue |

Les deux coexistent : FullRun manuel/`only=` pour smoke ; pipeline pour la boucle ISA complète.

---

## Questions / décisions

### Verrouillées (Papa, 2026-12-11) — plus rien à trancher ici

| # | Question ouverte (ancienne) | Décision |
| --- | --- | --- |
| D1 | Défaut `max_parallel` 2 ou 3 ? | **2** (réglable en entrée) |
| D2 | Absorber revues #89/#90 dans le dash ? | **Non** — 1 dash upsert **avec liens** ; revues complètes inchangées ; **P5 hors périmètre** |
| D3 | Wake human-tick toujours ou opt-in ? | **Opt-in** — `wake_pipeline=false` par défaut ; `true` via lien dash |
| D4 | `close-prep` avec LLM `fr-close-max` ? | **Sans LLM** — 100 % déterministe |
| D5 | Chemin ISA démo E2E ? | **Nouvelle** : `MEMORY/WORK/2026-12-11-pipeline-demo/ISA.md` (ISATool, branche jetable jamais fusionnée) |
| D6 | Timeouts / reprises ? | Early-exit ; idle **4 min** ; soft **23**/28 → DONE\|PARTIAL ; reprise PARTIAL max **2**/cellule |

### Encore ouvert (non bloquant pour le plan)

- Calendrier lot LifeOS ISC-strict (retirer transition `--feature/--agents`).
- Qui crée / pousse la branche jetable pipeline-demo et scaffold ISATool (lot E2E dédié).

---

## Critères « plan OK » (revue)

- Inventaire §0 : chaque brique citée avec chemin:ligne présent sur `main` @ `3502818`.
- Aucune duplication prescrite (toute étape = `uses`/script existant).
- 0 LLM dans le routeur **et** dans `close-prep` (D4) ; timeout 28 + politique D6 (early-exit / idle 4 / soft 23 / PARTIAL≤2) ; `max_parallel` défaut 2 ; pas de param model ; stops 124/137/limit sans relance aveugle.
- Lots P1–P4 incrémentaux (P2 = wrapper timeouts + chaînage ; P5 hors scope), E2E sur ISA pipeline-demo (D5) only.
- Interdits : pas de merge auto, pas de push main, pas de toucher vraies ISA.
)
