# Plan — parallélisation FullRun (`_agent-run`)

**Statut :** plan seulement (aucun workflow modifié dans cette PR).  
**Objectif :** accélérer les FullRun ISA (étapes vera → serena → build → verify → max → close) sans affaiblir les garde-fous (acteur LordThiouk, `ISA_STAMP_KEY`, jamais `main`/`master`, pas de fusion auto).

Références d’existant citées `fichier:ligne` = dépôt `LordThiouk/lifeos-ci` sauf mention contraire (`galass-ci`, `lifeos`).

---

## A. Validation humaine facile (`/human-tick`)

### Existant

| Élément | Où |
| --- | --- |
| Garde acteur `LordThiouk` sur tout run `_agent-run` | `.github/workflows/_agent-run.yml:119` |
| Secret `ISA_STAMP_KEY` (optionnel côté call, exigé pour tick/sign) | `_agent-run.yml:80-81`, étape clé `:644-667` (mask, fichier `0600`, ≥ 64 hex) |
| Micro-workflow **galass-ci** `isa-human-tick.yml` : `workflow_dispatch` (pas commentaire PR), une ISC, `github.actor` + `triggering_actor == LordThiouk`, `bun ISATool.ts human-tick` puis `human-verify`, gitleaks épinglé, push branche cible | `galass-ci/.github/workflows/isa-human-tick.yml` (entier) — **absent** de lifeos-ci (`INVENTAIRE.md:393-396`) |
| Outil LifeOS : `human-tick` / `human-verify`, clé **uniquement** via env `ISA_STAMP_KEY`, refuse si absente/invalide (exit 3), refuse si non `[scope:human]` (exit 4) | `lifeos/LIFEOS/TOOLS/ISATool.ts` (bloc `human-tick`/`human-verify`) + `HumanTick.ts` |
| Marqueur `[scope:human — …]` dans fixtures ISA | `opencode/tests/fixtures/isa-driver-lot.md:55` |
| Commentaires PR : **création** de PR brouillon seulement (`gh pr create --draft`) ; **aucun** `gh pr comment` / preuve tick | `_agent-run.yml:1477-1491` ; notification webhook séparée `opencode/notify.sh` |
| Inventaire : human-tick à porter depuis galass si lifeos-ci le garde | `INVENTAIRE.md:380-396`, `:430` |

### Conception proposée

1. **Nouveau workflow** lifeos-ci (ex. `isa-human-tick.yml` ou `fr-human-tick.yml`) déclenché par `issue_comment` sur PR (types `created`/`edited`), filtre :
   - corps commence par `/human-tick` suivi d’un ou plusieurs `ISC-…` ;
   - auteur du commentaire = `LordThiouk` (sinon ignore / refuse sans écrire l’ISA) ;
   - PR ouverte, head ≠ `main`/`master`.
2. **Découverte (sans cocher)** : avant tick, lister les cases candidates `[scope:human]` encore ouvertes dans l’ISA de la PR (commentaire « candidats »). **Interdit** d’ajouter `[scope:human]` automatiquement — le workflow ne fait que lire et lister.
3. **Exécution** : pour chaque ISC demandée qui est bien `[scope:human]` et non cochée → `bun lifeos/LIFEOS/TOOLS/ISATool.ts human-tick …` avec `ISA_STAMP_KEY` en env (mask), puis `human-verify` ; evidence = référence PR + SHA head + run id (phrase ≥ 20 car., une ligne).
4. **Refus** si secret absent/invalide, ISC hors scope human, déjà cochée, ou auteur ≠ LordThiouk — commentaire d’échec, pas de push.
5. **Preuve** : commentaire PR listant chaque case cochée, SHA, URL du run ; gitleaks sur le diff ISA ; push fast-forward sur la branche head (concurrency `isa-human-tick-<repo>-<branch>` comme galass).

### Fichiers à toucher (implémentation ultérieure)

- Nouveau : `.github/workflows/isa-human-tick.yml` (lifeos-ci ; `CI_TOKEN` + `LIFEOS_READ_TOKEN`, pas `GALASS_TOKEN`).
- Éventuel helper : `opencode/human-tick-pr.sh` (parse commentaire, liste candidats, corps de preuve).
- Docs : `README.md` (commande `/human-tick`), tests shell miroir `opencode/tests/…`.
- Réutiliser LifeOS `ISATool.ts` / `HumanTick.ts` (pas de duplication de crypto).

### Risques

- Faux positifs sur commentaires contenant `/human-tick` hors intention → ancrer le motif en début de ligne + allowlist auteur.
- Fuite de clé si mal maskée → même modèle que `_agent-run.yml:655-660` / galass human-tick.
- Course avec un build qui pousse la même branche → concurrency group partagé ou rebase+retry.
- Evidence trop courte refusée par ISATool (`weakNote`) → gabarit fixe côté CI.

### Critères d’acceptation

- Un commentaire `/human-tick ISC-x` d’un non-LordThiouk ne modifie jamais l’ISA.
- Sans `ISA_STAMP_KEY` (ou clé invalide) : run en échec + commentaire refus ; aucune coche.
- Seules les ISC déjà marquées `[scope:human]` sont acceptées ; une ISC build est refusée (exit 4).
- Le workflow **n’écrit jamais** un marqueur `[scope:human]` ; un job « list » montre les candidats.
- Après succès : commentaire preuve (ISC, SHA, run) + `human-verify` vert + gitleaks clean.

---

## B. Build multi-branches (grille par feature)

### Existant

| Élément | Où |
| --- | --- |
| Assemblage FullRun : 4 builds **en parallèle par rôle** (aditi-ui, engineer, anvil, forge-code), **une seule** branche `inputs.branch` | `fr-fullrun.yml:134-212` |
| Wrappers build → `_agent-run` (`chain_phase: build`, etc.) | `fr-build-*.yml` |
| Concurrency **par dépôt+branche** (pas de 2 push concurrents sur la même branche) | `_agent-run.yml:124-126` (`agent-{repo}-{branch}`) |
| Timeout opencode configurable 10–90 min (défaut build wrappers souvent 15) | `_agent-run.yml:63-67` ; ex. `fr-build-engineer.yml:55-58` |
| Push FF + rebase avant push ; conflit = échec | `_agent-run.yml:1419-1445`, `:1477-1491` |
| Découpe features / fichiers / hash (outil bash, sans modèle) | `opencode/isa-features.sh` (`list`, `files`, `hash`, `filter`) |
| Matrix `max-parallel: 1` seulement dans `pipeline.yml` (tâches sérialisées) | `pipeline.yml:42-47` |
| **Absent** : branches `build/<isa>/<feature>-<run_id>`, grille par feature, sérialisation par chevauchement de fichiers, job de fusion vers la branche PR |

### Conception proposée

1. **Job planificateur** (lecture ISA) : `isa-features.sh list` + `files` → matrice de features ; construire un graphe d’arêtes « partagent ≥ 1 chemin » → composants / ordre topologique (features disjointes en parallèle, overlapping en série).
2. **Grille** : un job `_agent-run` (ou brick build choisie) par feature sur branche  
   `build/<isa-slug>/<feature>-<run_id>` coupée au **même SHA** de la branche PR au démarrage.
3. **Paramètres** : `timeout_minutes=28` (borné) ; `max-parallel` input réglable (défaut prudent, ex. 2–3).
4. **Concurrency** : `group: agent-<repo>-<branch-de-job>` pour que deux jobs ne poussent jamais la même ref (déjà le pattern `_agent-run`).
5. **Job regroupement** : merge/rebase ordonné des `build/…` dans la branche PR ; **stop + signal** (commentaire / summary) au premier conflit ; jamais `--force` ni merge sur `main`/`master`.
6. **Signature carry** : rester compatible avec `sign_carry_step` (`_agent-run.yml:1501+`) — décider si la signature build se fait après fusion (recommandé) pour un seul SHA ancré.

### Fichiers à toucher

- Nouveau orchestrateur : ex. `.github/workflows/fr-build-parallel.yml` (+ évent. script `opencode/feature-overlap.sh`).
- Adaptation légère des briques `fr-build-*.yml` / `fr-fullrun.yml` pour appeler la grille (sans casser le chemin séquentiel actuel).
- Tests : overlap déterministe, refus double-push, conflit de merge signalé.

### Risques

- Features mal annotées (fichiers manquants dans l’ISA) → faux parallèle et conflits tardifs.
- Explosion de branches orphelines → nettoyage / TTL documenté.
- Carry / buildGuard ancré sur un SHA intermédiaire vs SHA fusionné → signature après merge obligatoire.
- Quota / runners : `max-parallel` trop haut → file d’attente ou quotas modèles.

### Critères d’acceptation

- Toutes les branches `build/…` d’un run partent du **même** SHA parent.
- Deux features partageant un fichier listé ne tournent jamais en parallèle (preuve via ordonnancement du planificateur).
- `timeout_minutes` effectif = 28 ; `max-parallel` respecté.
- Concurrency : un seul job actif par nom de branche poussée.
- Conflit au regroupement → job rouge + message explicite (features en cause) ; branche PR non force-pushée.
- Chemin FullRun non parallèle reste disponible (pas de régression `fr-fullrun` actuel).

---

## C. Verify en parallèle (feature × {code-reviewer, Silas, Forge})

### Existant

| Élément | Où |
| --- | --- |
| 3 briques verify, `read_only_target: true`, input `feature`, `no_cache` | `fr-verify-code-review.yml:46-79`, `:173-178` (idem silas / forge-audit) |
| Cache verdicts sur `verify/<isa>/<feature>/<role>` ; hit PASS → `model=cache` | `_agent-run.yml:396-444` (`no_cache` ignore le hit `:423-425` ; hit `:432-438`) |
| Écriture état verify (jamais la branche feature) | `_agent-run.yml:1598-1671` |
| Concurrency verify élargie (repo+branch+job+feature) | `_agent-run.yml:125` |
| `isa-features.sh` + `verify-verdict.sh` (get/put/assemble) ; seul PASS même hash réutilisé | `opencode/verify-verdict.sh:11-14`, `:56-76` |
| `fr-sign-verify.yml` : exige 3 PASS au hash courant puis signe carry étape 5 | `fr-sign-verify.yml:1-14`, `:107-117`, `:119-150` |
| Assemblage FullRun : verify **séquentiel** code-review → forge-audit → silas (pas de grille) | `fr-fullrun.yml:214-287` |
| Doc « Verify par feature » (lancement manuel unitaire) | `README.md:24-70` |
| **Absent** : matrice feature×rôle parallèle ; rejet forcé d’un PASS `model=cache` ; commentaires PR revue complète + tableau récap |

### Conception proposée

1. **Planificateur** : liste des features à vérifier → matrice `feature × {code-review, silas, forge-audit}` (rôles = agents des 3 briques).
2. Chaque cellule : checkout branche `verify/<isa>/<feature>/<role>-<run_id>` (ou réutiliser `verify/<isa>/<feature>/<role>` existant) coupée au **même SHA** de la branche PR ; `read_only_target=true` ; **`no_cache=true` forcé**.
3. **Porte anti-cache** : si le résultat affiche `model=cache` (ou statut dérivé d’un hit), le job **échoue** même si verdict PASS — un verify parallèle doit être un rejeu réel.
4. **Commentaire PR par cellule** : corps entier de la revue (feature, rôle, SHA, verdict, points bloquants) via `gh pr comment` (nouveau ; aujourd’hui inexistant dans `_agent-run`).
5. **Commentaire récap** (job final) : tableau markdown feature × 3 rôles ; une feature n’est PASS que si les 3 rôles sont PASS.
6. Enchaîner `fr-sign-verify` (ou équivalent) **uniquement** pour les features 3×PASS au hash courant.

### Fichiers à toucher

- Nouveau : `.github/workflows/fr-verify-parallel.yml` (matrix + jobs post/récap).
- `_agent-run.yml` : option/garde « refuse model=cache » (ou détection dans le job wrapper) — **hors de cette PR plan**.
- Helper post-commentaire : `opencode/pr-review-comment.sh`.
- Branchement optionnel depuis `fr-fullrun.yml` (`start_phase=verify`).
- Tests : forcer no_cache ; simuler `model=cache` → échec ; assemble 2/3 PASS → feature non PASS.

### Risques

- Volume de commentaires GitHub (N features × 3) → pagination / taille max ; tronquer avec lien artifact si besoin.
- Coût runners / quotas modèles × 3N.
- Désalignement SHA si la branche PR bouge pendant la grille → figer `head_sha` en output du planificateur et le propager.
- Confusion rôles (`code-review` vs `code-reviewer`, forge-audit vs Forge) — aligner sur `fr-sign-verify.yml:138` (`code-reviewer,forge,silas`).

### Critères d’acceptation

- Toutes les cellules partent du même SHA ; `no_cache` toujours true.
- Un run qui produirait `model=cache` est **rouge** (preuve dans les logs).
- Chaque cellule poste un commentaire (feature, rôle, SHA, verdict, bloquants).
- Récap : feature PASS ⇔ 3 rôles PASS ; sinon BLOCK explicite.
- `fr-sign-verify` ne signe que les features 3×PASS au hash courant.
- Aucun push sur la branche de fonctionnalité (seulement `verify/*` + commentaires).

---

## D. Max parallèle (un job par feature)

### Existant

| Élément | Où |
| --- | --- |
| Brique `fr-close-max.yml` : agent `max`, `start_step: max`, input `feature` relayé au préflight | `fr-close-max.yml:46-50`, `:149-168` |
| FullRun : **un** job `max` après toute la chaîne verify | `fr-fullrun.yml:289-314` |
| Porte : Max PASS obligatoire en fin de chaîne (doc) | `README.md:95` |
| Commentaires PR revue Max : **absents** (même lacune que verify) | — |

### Conception proposée

1. Même principe que C : **un job Max par feature** (matrice), sur le SHA figé post-verify / post-sign.
2. Chaque job lit uniquement le périmètre feature (via `feature=` déjà supporté) ; timeout dédié (à caler, ex. ≤ 15–28).
3. **Revue complète en commentaire PR** (feature, SHA, verdict, écarts) + récap tableau.
4. Close global : PASS seulement si **toutes** les features requises ont Max PASS (et carry cohérent).

### Fichiers à toucher

- Nouveau : `.github/workflows/fr-max-parallel.yml` ou extension de `fr-close-max` + orchestrateur.
- `fr-fullrun.yml` : brancher la grille Max après verify parallèle.
- Helper commentaires (partagé avec C).

### Risques

- Max « global » vs Max « feature » : risque de verdict local trop optimiste — exiger quand même une passe d’assemblage / preflight close.
- Dépendance stricte aux signatures verify par feature (`fr-sign-verify`) avant Max.
- Même pression commentaires / quotas que C.

### Critères d’acceptation

- N features → N jobs Max, même SHA de départ.
- Chaque job poste la revue complète en commentaire.
- Close/global rouge si une feature Max est BLOCK ou absente.
- Pas de push `main`/`master` ; pas de merge automatique.

---

## Synthèse écarts (existe → manque)

| Volet | Déjà là | Manque |
| --- | --- | --- |
| A Human | ISATool human-tick/verify + secret + garde LordThiouk ; galass `workflow_dispatch` | Workflow lifeos-ci ; déclencheur commentaire `/human-tick` multi-ISC ; liste candidats sans auto-`[scope:human]` ; commentaire preuve |
| B Build | Builds parallèles **par rôle** ; concurrency par branche ; `isa-features.sh` | Grille **par feature** ; branches `build/…` ; sérialisation overlap fichiers ; merge-back + signal conflit ; timeout 28 / max-parallel réglable |
| C Verify | Feature + read-only + cache `verify/*` + `no_cache` + sign-verify 3 PASS | Matrix feature×3 rôles ; no_cache forcé + rejet `model=cache` ; commentaires revue + récap ; SHA figé |
| D Max | Brique max + input feature | Grille par feature ; commentaires revue ; agrégation close |

---

## Questions pour Papa (décisions bloquantes)

1. **Human-tick** : porter le modèle galass (`workflow_dispatch`) **et** le commentaire `/human-tick`, ou uniquement le commentaire PR ?
2. **Build parallèle** : quels agents build tournent par feature (engineer seul ? les 4 rôles ?) et valeur par défaut de `max-parallel` ?
3. **Signature carry build** : uniquement après le job de regroupement (recommandé), ou aussi sur chaque branche `build/…` ?
4. **Verify** : conserver le cache `verify/*` pour les runs manuels non-parallèles, tout en forçant `no_cache` + rejet `model=cache` sur la grille parallèle ?
5. **Commentaires PR** : sur le dépôt **cible** (PR de la feature) ou sur lifeos-ci ? Limite de taille (tronquer vers artifact) ?
6. **Max** : une feature Max PASS suffit-elle pour avancer le carry feature-par-feature, ou faut-il un Max global final en plus de la grille ?

---

## Hors scope de cette PR

- Aucune modification de workflow YAML exécutable.
- Aucun merge, aucun push sur `main`.
- Aucun paramètre `model` imposé (défaut conservé).
- Aucun secret affiché.
