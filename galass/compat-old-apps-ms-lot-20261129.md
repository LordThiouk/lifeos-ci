# Compatibilité des anciennes apps prod avec le nouveau backend (multistop + lot)

Travail **lecture seule sur le code**. La branche cible de ce job est `Galass_backend@cursor/compat-old-apps-report-20261129`, créée depuis `6fcea7ac3` (`integration/ms-lot-20261129`). Aucun correctif applicatif.

## Unique fichier autorisé à commiter

`docs/reports/compat-old-apps-ms-lot-20261129.md`

- Crée ce fichier **tôt** (ébauche avec le verdict provisoire et ce que tu as déjà vu), commit `wip: ébauche rapport compat anciennes apps`, puis mets-le à jour et recommence un `wip:` au fil de l'analyse, pour ne rien perdre si le job est coupé.
- N'ajoute, ne modifie et ne commite **aucun autre fichier**. Pas de code PHP, pas de test, pas de migration, pas d'ISA.
- Aucun `git push` (le workflow pousse après gitleaks). Aucun merge, aucun force-push, aucune poussée vers `main`, `master` ou `integration/ms-lot-20261129`.

## Objectif

Papa déploie **demain le backend seul**. Les apps Rider et Driver **en production resteront les anciennes versions** (branches `main` des apps). Il faut dire si ces anciennes apps marchent encore avec le nouveau backend `integration/ms-lot-20261129` (SHA `6fcea7ac3`).

## Références figées (à utiliser telles quelles)

| Rôle | Dépôt | Réf | SHA court |
|---|---|---|---|
| Backend **prod actuelle** | `Galass_backend` | commit de prod | `b2ad3eb` (`b2ad3ebeb3`) |
| Backend **nouveau** (MS + lot) | `Galass_backend` | `6fcea7ac3` (base de cette branche) | `6fcea7ac3e` |
| App Rider **en prod** | `Galass_Rider` | `main` | `7984da70d9` |
| App Driver **en prod** | `Galass_Driver` | `main` | `9b34386f19` |

Attention : `Galass_backend@main` n'est **pas** la prod (`main` a vu un revert de PR #11). Compare **`b2ad3eb`** (prod) vs **`6fcea7ac3`**, pas `main`.

Si un SHA d'app a bougé : note le SHA réel vu, et continue.

Les dépôts Rider et Driver sont en `extra_repos` : lecture seule, aucun commit ni push.

## Périmètre d'analyse

Compare l'API backend utilisée par les apps Rider et Driver.

Cherche tout changement **cassant ou risqué** pour une ancienne app :

1. **Validation** : nouveaux champs requis (`required` / `sometimes` devenu `required` / règle plus stricte) sur les routes que les apps appellent.
2. **Routes** : renommées, déplacées, méthodes changées, ou supprimées.
3. **Filtre de services** : `is_visible`, `sort_order`, `scopeVisible`, listes / création de course / services actifs. Un service existant (y compris sans la colonne, ou null) reste-t-il visible pour une ancienne app ? Un service caché disparaît-il de l'accueil ?
4. **Formats de réponse** : champs renommés, types changés, structure `stops` / itinéraire / tarif, enveloppes `remark` / `data`, pagination.
5. **Événements push / Pusher** : noms d'événements, canaux, charges utiles attendues par les anciennes apps.

Croise avec les branches `main` des apps : quels champs elles **envoient** et **lisent** (clients API, modèles, parseurs JSON, listeners Pusher). Limite-toi aux chemins d'API réellement utilisés (ignore le back-office web sauf s'il partage une validation qui touche l'API mobile).

## Livrable

Le rapport (en français, court, **verdict d'abord**) dans `docs/reports/compat-old-apps-ms-lot-20261129.md` doit contenir :

1. **Verdict** en une phrase : les anciennes apps Rider et Driver de prod marchent-elles demain avec le nouveau backend ? Oui / oui avec réserves / non.
2. Un tableau classé **cassant** / **risqué** / **sans risque**, chaque ligne avec : changement, effet pour l'ancienne app, preuve `fichier:ligne` (côté backend **et** app si tu as le croisement).
3. Une section « ce qui ne casse pas » (ex. champs optionnels ajoutés, routes nouvelles non appelées par l'ancienne app, défaut `is_visible=true`).
4. Si tu n'as pas eu le temps de tout couvrir : dis exactement ce qui a été vu et ce qui manque.

N'affiche aucun secret, aucun mot de passe, aucune URL d'hôte de staging, aucune adresse IP.

## Méthode

- Compare par `git diff b2ad3eb..6fcea7ac3` (ou les SHA réels) en te limitant à routes, contrôleurs API, FormRequest / validation, resources / transformers, modèles Service / Ride / stops, événements push/Pusher, migrations pertinentes.
- Exclure `node_modules`, `.git`, `dist`, `build`, `vendor`, `.venv` de tout `rg` / `grep` / `find` / glob (`rg --glob '!vendor' --glob '!node_modules'`). Arrête-toi après deux passes vides.
- Ne lis pas de logs entiers. Ne te perds pas dans les vues admin.
- Interdit : modifier le code applicatif ; merge ; force-push ; poussée vers `main` ou `master` ; écrire un secret ou une fausse clé en dur ; te connecter à un serveur.
- Si tu atteins une limite d'usage modèle ou si le temps manque : arrête-toi, commite le rapport partiel déjà écrit, et copie-le aussi dans `/tmp/task_done.md`.

## Fin

`/tmp/task_done.md` : chemin du rapport, SHA des commits, verdict en une phrase, nombre d'items cassants / risqués / sans risque. Pas de PHPUnit, pas de correctif.
