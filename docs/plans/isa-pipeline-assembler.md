# Plan — assembleur ISA (`isa-pipeline`)

**Statut :** plan seulement (aucun workflow modifié dans cette PR).  
**Base :** `origin/main` @ `3502818` (= merge #91).  
**Appui :** plan parallèle #84 `docs/plans/agent-run-parallel.md` (PR ouverte, **non** sur main) — **ne pas le remplacer** ; ce document assemble les briques déjà livrées (#85–#91 + vera/serena/close/ISATool).  
**Objectif :** un routeur déterministe (bash pur, 0 LLM, 0 quota) qui enchaîne vera → serena → build-parallel → verify-parallel → max-parallel → max-global → pause-human → close-prep, avec reprise humaine et tableau de bord PR unique.

Interdits figés : jamais `main`/`master`, jamais merge auto, jamais push main, jamais param `model` imposé, jamais secret affiché, jamais toucher les vraies ISA (démo = antenly#97 / ISA human-tick).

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
| Démo E2E (hors lifeos-ci) | antenly#97 — **OK** pour E2E futur ; ne pas cocher HT-3 ni toucher vraies ISA |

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
          ┌─────────┬─────────┬─────┴──────┬──────────┬─────────┐
          ▼         ▼         ▼            ▼          ▼         ▼
     fr-plan-    fr-plan-  fr-build-   fr-verify-  fr-max-   fr-close-
     vera.yml    serena    parallel    parallel    parallel  max.yml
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
| `build-parallel` | `fr-build-parallel.yml` — `timeout_minutes=28`, `max_parallel` entrée assembleur (défaut **2** ou **3**, réglable), features filtrées |
| `verify-parallel` | `fr-verify-parallel.yml` — idem, porte cache déjà on |
| `max-parallel` | `fr-max-parallel.yml` avec `run_global=false` si étape dédiée max-feature ; puis |
| `max-global` | même workflow `run_global=true` **ou** job global déjà prévu dans #90 — **ne pas** inventer un 3ᵉ Max |
| `pause-human` | met à jour dash + stop (attente `/human-tick`) |
| `close-prep` | `fr-close-max.yml` en mode récap/clôture **sans** merge ; puis stop |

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
| Lot P2+ | Après `status=ok`, step optionnel `wake-pipeline` : `gh workflow run isa-pipeline.yml` (CI_TOKEN) **si** input/flag `wake_pipeline=true` ou détection marker dash « paused-human » sur la PR |
| Caller produit | `docs/templates/product-isa-human-tick-caller.yml` reste le déclencheur `/human-tick` ; **ne pas** modifier galass |

Reprise = le routeur relit l’ISA (ISC cochées) et choisit la **seule** prochaine étape (souvent `verify-parallel` / `max-parallel` / `close-prep`), jamais un FullRun depuis vera.

---

## C. Boucles / garde-fous (modèles gratuits)

| Garde-fou | Comportement |
| --- | --- |
| Concurrence | `concurrency.group: isa-pipe-${target_repo}-${branch}-${isa_slug}` + `cancel-in-progress: false` ; réutilise aussi les groupes existants human-tick (`isa-human-tick.yml:104`) et `_agent-run` (`:139-141`) |
| Timeout | `timeout_minutes=28` sur **toutes** les cellules opencode dispatchées par l’assembleur (déjà défaut build-parallel ; imposer aux vera/serena/verify/max via inputs) |
| `max_parallel` | entrée réglable, défaut **2** ou **3** (trancher Papa — voir §Questions) ; propagée telle quelle aux grilles #89/#90/#91 |
| Pas de `model` | omit input ; bascule = `models.txt` + `quota.sh` |
| BLOCK verify/max | **uniquement** rebuild mono-feature (`fr-fullrun` `feature=` / retry #89-#90) ; **jamais** vera/serena ; autres features gardent PASS si hash ISC inchangé |
| Essais BLOCK | max **2** tentatives build→verify/max pour une feature ; puis `pause-human` + alerte dash/PR |
| exit **124** (timeout) | status `timeout` (`_agent-run.yml:1228-1230`) → **stop propre**, cellule exacte sur PR, **ne pas** relancer automatiquement |
| exit **137** / OOM | traiter comme stop propre (même politique 124) |
| quota / limit | status `quota` (`:1214-1219`, `:1828-1833`) → stop, pas de `_next`, pas de re-dispatch assembleur |
| Reprise après stop | manuelle ou wake human-tick ; routeur ne rejoue **que** le morceau manquant (features/ISC concernées) |

---

## D. Tableau de bord unique PR produit

### Existant

- `pr-review-comment.sh` poste **un nouveau** commentaire par cellule / récap (`post_issue_comment` POST only `:35-41`).
- human-tick poste aussi des commentaires par ISC.

### Cible assembleur

1. **Un** commentaire PR produit, identifié par marqueur HTML stable ex. `<!-- isa-pipeline-dashboard:v1:${isa_slug} -->`.
2. Extension minimale du helper (lot P1) : `upsert-dashboard --repo --pr --marker --body-file` = find comment by marker → PATCH, sinon POST.  
   Réutilise `truncate` (`:64-83`) et `find-pr` (`:43-61`). **Interdit** commenter `extra_repos` (décision #84-5).
3. Contenu dash (mis à jour **en place** à chaque advance) :
   - étape courante / prochaine
   - matrice features × (build / verify3 / max) PASS|BLOCK|PENDING|TIMEOUT|QUOTA
   - essais restants
   - ISC human ouvertes + lien `/human-tick`
   - SHA figé, run lifeos-ci
4. Les `post-cell` / `post-recap` #89/#90 peuvent rester pour le détail **ou** être progressivement absorbés dans le dash (trancher Papa) — l’assembleur ne doit pas doubler le bruit sans décision.

---

## E. `close-prep`

| Règle | Détail |
| --- | --- |
| Préconditions | routeur : ISA 100 % (toutes ISC `[x]` + signatures cohérentes) ; Max global PASS ; plus de `[scope:human]` ouvert |
| Action | appelle `fr-close-max.yml` (réemploi) pour récap final / close agent ; met dash → `DONE` |
| Stop | **aucun** merge, **aucun** push `main`/`master`, **aucune** suppression `build/*` |
| Sortie | commentaire final + `next_step=done` ; nouveaux dispatches no-op |

---

## F. Lots incrémentaux (P1, P2, P3…) — PR séparées

Chaque lot = **PR séparée** (livrable indépendamment reviewable), mais **incrémental** en code (P2+ s’appuie sur le squelette P1). Critères testables, E2E sur **ISA démo** uniquement (antenly#97 / chemin démo human-tick — **pas** #40/#41/#50/#52/#53).

### P1 — Routeur + skeleton `isa-pipeline.yml`

| | |
| --- | --- |
| **Fichiers** | `opencode/isa-pipeline-router.sh` (nouveau) ; `opencode/tests/isa-pipeline-router-test.sh` ; `.github/workflows/isa-pipeline.yml` (dispatch+call, job route → echo décision ; **stubs** d’appel ou dry-run) ; éventuellement `opencode/pr-review-comment.sh` + `upsert-dashboard` |
| **Réutilise** | `isa-features.sh`, `human-tick-pr.sh candidates`, `verify/max/build-*-plan.sh` en lecture |
| **Acceptation** | tests fixture ISA 3 features : table de décision A vérifiée ; concurrency group posé ; 0 LLM ; CI scripts+gitleaks verts ; gitleaks local OK |
| **E2E démo** | dry-run routeur sur checkout antenly#97 ISA démo (lecture) ; aucun tick réel requis |

### P2 — Chaînage auto + wake human-tick

| | |
| --- | --- |
| **Fichiers** | `isa-pipeline.yml` (advance dispatch CI_TOKEN) ; delta minimal `isa-human-tick.yml` (step wake optionnel) ; tests dispatch dry |
| **Réutilise** | pattern `_next.yml:91+` / `fr-fullrun.yml:475-544` (dispatch sans model si absent) |
| **Acceptation** | fin d’étape fictive verte → un seul re-dispatch ; human-tick `status=ok` → wake ; 124/quota → **pas** de wake ; 0 min produit |
| **E2E démo** | pipeline dry sur lifeos-ci + commentaire dash sur antenly#97 |

### P3 — Branchement briques réelles (vera→…→max)

| | |
| --- | --- |
| **Fichiers** | `isa-pipeline.yml` jobs `uses:` vers `fr-plan-vera`, `fr-plan-serena`, `fr-build-parallel`, `fr-verify-parallel`, `fr-max-parallel` ; **aucun** fork de ces YAML |
| **Acceptation** | une passe démo : vera→serena→build→verify avec `timeout_minutes=28`, sans model ; BLOCK feature → ≤2 retries puis pause ; dash à jour |
| **E2E démo** | antenly#97 ; HT-3 reste `[ ]` sauf tick Papa |

### P4 — close-prep + politique stop 124/137/limit

| | |
| --- | --- |
| **Fichiers** | branchement `fr-close-max.yml` ; doc runbook stop/reprise ; tests routeur `done` |
| **Acceptation** | close-prep seulement si 100 % ; simulation timeout → stop + cellule ; pas de merge |
| **E2E démo** | close-prep sur ISA démo **complétée** (copie locale / branche test) |

### P5 (optionnel) — Unification commentaires dash

| | |
| --- | --- |
| **Fichiers** | `pr-review-comment.sh` upsert ; adapter collect #89/#90 pour écrire dans le dash |
| **Acceptation** | 1 seul commentaire dash vivant ; truncate OK ; pas d’extra_repos |

### Hors lots (rappels #84)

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

## Questions à trancher par Papa

1. **Défaut `max_parallel`** assembleur : **2** ou **3** ?
2. Dash : **absorber** les commentaires cellule #89/#90 dans le commentaire unique, ou les **garder** + dash résumé ?
3. Wake human-tick : flag input `wake_pipeline` (opt-in) ou **toujours** si marker dash `paused-human` ?
4. `close-prep` : suffit-il `fr-close-max` tel quel, ou faut-il un mode `recap-only` sans agent LLM ?
5. Chemin ISA démo canonique pour E2E P3+ (toujours antenly#97 `MEMORY/WORK/2026-12-10-human-tick-demo/ISA.md` ?)

---

## Critères « plan OK » (revue)

- Inventaire §0 : chaque brique citée avec chemin:ligne présent sur `main` @ `3502818`.
- Aucune duplication prescrite (toute étape = `uses`/script existant).
- 0 LLM dans le routeur ; timeout 28 ; pas de param model ; stops 124/137/limit sans relance.
- Lots P1–P4 indépendants, E2E démo only.
- Interdits : pas de merge auto, pas de push main, pas de toucher vraies ISA.
)
