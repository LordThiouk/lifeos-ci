# Plan staging + preuves ISA (lecture seule, rapport seul)

Travail **lecture seule sur le code**. Branche cible : `Galass_backend@cursor/plan-staging-isa-20261129`, créée depuis `6fcea7ac3` (`integration/ms-lot-20261129`). Aucun correctif applicatif. Aucun déploiement. Aucun lancement Artemis. Aucune case ISA à cocher. Aucune connexion serveur.

## Unique fichier autorisé à commiter

`docs/reports/plan-staging-isa-20261129.md`

- Crée une **ébauche tôt** (sommaire + verdict provisoire), commit `wip: ébauche plan staging/ISA`, puis mets à jour et recommence un `wip:` après chaque point terminé, pour ne rien perdre.
- N'ajoute, ne modifie et ne commite **aucun autre fichier**.
- Aucun `git push` (le workflow pousse après gitleaks). Aucun merge, aucun force-push, aucune poussée vers `main`, `master` ou `integration/ms-lot-20261129`.
- N'affiche aucun secret, aucun mot de passe, aucune URL d'hôte de staging, aucune adresse IP.

## Références figées

| Rôle | Réf | SHA |
|---|---|---|
| Backend intégration (MS+lot, tests verts) | `integration/ms-lot-20261129` / base de cette branche | `6fcea7ac3` (`6fcea7ac3e`) |
| Backend actuellement sur le staging | commit `b638445` = MS + merge local #19 (KYC helpers). Disponible sur GitHub via `backup/staging-e2e-l5-20261128` — `git fetch origin backup/staging-e2e-l5-20261128` si besoin. Ne pas écrire d'hôte. | `b638445` |
| Backend prod actuelle | `b2ad3eb` | `b2ad3ebeb3` |
| Rider lot | `Galass_Rider@feat/lot-w2-rider` | `cc65dbc` (`cc65dbc503`) |
| Driver lot | `Galass_Driver@feat/lot-w2-driver` | `42a298f` (`42a298f48d`) |
| Rider prod (ancienne app) | `Galass_Rider@main` | `7984da70d9` |
| Driver prod (ancienne app) | `Galass_Driver@main` | `9b34386f19` |
| Harnais L5-wire (cible du report virtualscene) | `galass-emu-actions-pub@cursor/e2e-lot-l5-admin-wire-e410` | tip à relire |
| Correctif virtualscene source | `galass-emu-actions-pub` PR #18 / `63a6136` (main) | `63a6136` |

Dépôts extra (lecture seule, aucun commit) : `Galass_Rider`, `Galass_Driver`, `galass-emu-actions-pub`. `git fetch` les refs ci-dessus.

ISA à lire sur cette branche :
- Multistop : `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`
- Lot : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` (et ISA enfants Rider/Driver lot dans les extra-repos si les cases sont miroir).

Papa a lu ~125/154 (MS) et ~37/58 (lot) : **recompte toi-même** les cases `[x]` / `[ ]` (et variantes) et donne le compte réel. Ne coche rien.

Contexte déjà validé par Papa (à prendre comme donné, pas à relitiger) :
- Coupure inscription chauffeur ancienne app (image obligatoire) : acceptée. Pas de changement de `RegisterController`.
- Rotation Pusher : APRÈS la prod, pas avant.
- Pas de merge main ni déploiement prod tant que les ISA MS et lot ne sont pas complets via FullRun.
- Demain = déploiement **STAGING** pour produire les preuves. Prod ensuite.
- Utilisateur MySQL staging dédié : déjà fait. Branche backup GitHub `backup/staging-e2e-l5-20261128` : déjà poussée.
- Intégration 328/328 tests : OK, pas de merge.

## Livrable — structure du rapport (français, verdict d'abord, marquer ce qui n'est pas vérifié)

### Point 1 — Apps lot vs backend, puis plan de redéploiement staging (non exécuté)

- Les branches Rider `feat/lot-w2-rider@cc65dbc` et Driver `feat/lot-w2-driver@42a298f` appellent-elles des routes ou champs qui n'existent **que** dans le backend lot (`is_visible`, `sort_order`, nouvelles routes KYC/caméra/services, etc.) ?
- Preuves `fichier:ligne` côté app **et** backend. Comparer ce que le staging a aujourd'hui (`b638445` = MS+#19, sans le code lot) vs l'intégration `6fcea7ac3`.
- Puis **plan exact** (commandes, sans IP ni secret) pour redéployer le staging sur `integration/ms-lot-20261129` + #19 : nouvelle branche locale, backup GitHub `backup/...`, sauvegarde `.env` avant, rollback = `b638445`, migration lot sur `galass_db_staging` seulement, `E2E_ROUTES` actif staging seulement. Points d'arrêt « OK Papa » avant chaque action irréversible. Ne l'exécute pas.

### Point 2 — ISC ouverts qui demandent staging ou appareil

Pour chaque ISC ouvert des deux ISA (et miroirs enfants si utile) qui exige staging ou appareil : ISC, preuve tierce attendue, outil (smoke HTTP, Artemis, adb, logs), ce qui manque (jetons smoke, GO Papa, appareil).
Couvrir explicitement :
- ISC-24.1 / 24.2 : quels jetons smoke faut-il (noms seulement, hors Git) ;
- ISC-39.x Pusher `STOP_COMPLETED` rider-user / rider-driver ;
- ISC-23 / 45 / 45.1 et ISC-22 / 22.1 / 22.4 : ce qui se prouve sur staging ;
- caméra Driver 21.x, bugs 80–84, photo Rider 85, pushs arrière-plan 61.x si ouverts.
Donner le **compte réel** des cases ouvertes (total `[x]` / total cases, et liste des ouvertes pertinentes).

### Point 3 — Correctif virtualscene (lecture seule, à passer à Cursor)

Diff exact à reporter depuis PR emu #18 (`63a6136`) vers `cursor/e2e-lot-l5-admin-wire-e410` : fichiers, lignes, contenu de `artemis-staging-e2e.yml` à changer (`hw.camera.back=virtualscene` via script `.sh`, GPU `swangle_indirect`). Quels ISC lot l'essai 5 **peut** fermer (21.x, 22, 80–85) et lesquels **non**. Ne code pas le correctif, ne lance pas Artemis.

### Point 4 — Anciennes apps prod et confirmation d'arrêt

Les anciennes apps `main` Rider et Driver peuvent-elles atteindre la confirmation d'arrêt (route / bouton) ? Preuves `fichier:ligne`. (Les seuils numériques réels de la prod seront ajoutés à part, hors de ce job.)

### Point 5 — Plan prod écrit, non exécuté

Étapes a–f avec points d'arrêt OK Papa :
a) Sauvegarde DB prod + `.env` + `pusher.php`, restauration vérifiée dans une base temporaire.
b) Merge dans main (seulement ISA fermés + OK écrit).
c) Déploiement sans `git clean` (ne pas effacer les fichiers non suivis).
d) Migrations (lot : 2 colonnes ; `down()` propre). Confirme le nombre de lignes / fichiers.
e) Vérifications après déploiement, liste précise.
f) Retour arrière : `b2ad3eb`, annulation des migrations, restauration DB.
- Confirme : `#19` est-elle **absente** de `integration/ms-lot-20261129` (`6fcea7ac3`) ? Preuve (fichiers / routes e2e KYC présents ou non).
- Repli « main seul » (on dit 24 commits, 2 migrations push) : ce qu'il apporte et ce qu'il ne livre pas. Vérifie ces nombres si tu peux (`git log` / `git diff b2ad3eb..main --stat` et migrations), sinon marque non vérifié.

### Point 6 — Plan rotation Pusher (après la prod, non exécuté)

Tableau de bord Pusher (Papa), `.env`, `pusher.php` non suivi de la prod, risque pour les notifications, retour arrière. Sortir le secret du dépôt dans une PR séparée, plus tard. Aucune valeur de clé.

### Point 7 — Avis sur l'ordre FullRun

Avis argumenté, avec preuves, sur l'ordre : staging sur l'intégration → smoke → Artemis lot → preuves appareil Driver/Rider → verify → close (max) → plan prod. Goulots (appareils, jetons, quotas) et parallélisme possible (un job par branche, 3 max).

## Méthode

- Exclure `node_modules`, `.git`, `dist`, `build`, `vendor`, `.venv` de tout `rg` / `grep` / `find`. Arrête-toi après deux passes vides.
- Ne lis pas de logs entiers.
- Si le temps manque : commite le rapport partiel (points faits + « non couvert ») et `/tmp/task_done.md`. Si limite d'usage : arrête-toi de même.
- `/tmp/task_done.md` : chemin, SHA, verdict en une phrase, points terminés / manquants.

## Fin

Pas de PHPUnit, pas de correctif, pas de case ISA cochée, pas d'Artemis, pas de déploiement.
