# Revue pré-fusion stricte (LECTURE SEULE) — LordThiouk/Galass_backend PR #39

Branche : `fix/client-feedback-2026-12-17` (HEAD connu au lancement : `aba6a7f8`). Compare avec `main`.

## Règles absolues
- **LECTURE SEULE** : ne modifie aucun fichier du dépôt, ne committe rien, ne pousse rien, ne fusionne rien. Tu ne fais que lire, lancer les tests et rapporter.
- Ne lis ni n'affiche aucun secret (.env, tokens, clés).
- Recherches : exclus `vendor`, `node_modules`, `.git`, `storage`, `dist`, `build` de tout `rg`/`grep`/`find`/glob (ex. `rg --glob '!vendor' --glob '!.git'`). Arrête-toi après deux recherches vides.
- Chaque constat doit citer une preuve : `fichier:ligne` + extrait, ou sortie de commande. N'invente aucun résultat de test : colle la sortie réelle.
- Travaille par étapes courtes ; si le temps manque, écris quand même `/tmp/task_done.md` avec ce qui est prouvé et ce qui ne l'est pas.

## Étape 0 — Fichiers parasites
```
git fetch origin main
git log --oneline main..HEAD
git diff --stat main...HEAD
git show --stat aba6a7f8
git diff --name-status main...HEAD
```
Liste tout fichier inutile ou parasite avant fusion : prompts, comptes rendus de run, `task_done.md`, fichiers wip/autosave, images de test uploadées, etc. Le commit `aba6a7f8` (« wip(...): partial work (agent stopped) ») ajoute notamment `core/assets/images/driver/6b23f107d36a81797517575.jpg` et `core/assets/images/driver/6b23f16e568ff1797517678.jpg` : vérifie s'ils sont des artefacts de test (uploads générés par les tests) ou des fichiers nécessaires au produit. Signale chaque fichier à nettoyer avec son chemin exact. Ne supprime rien.

## Étape 1 — Vérifier les 4 correctifs ligne par ligne (`git diff main...HEAD`)
1. **Inscription chauffeur — nom/prénom** (`Api/Driver/Auth/FirebaseAuthController`) : `firstname`/`lastname` envoyés à l'authentification Firebase sont bien enregistrés ; pas d'écrasement d'une valeur existante non vide ; validation / longueur sûre (troncature ou rejet propre) ; pas d'effet sur Rider ni sur les autres flux.
2. **Suppression de compte et réinscription** (`Api/Driver/DriverController::deleteAccount`, `Api/User/UserController::deleteAccount`, trait `AnonymizesDeletedAccounts`, `CheckStatus`, contrôleurs d'inscription) :
   - suppression logique conservée (`is_deleted = Status::YES`) ;
   - TOUS les tokens Sanctum révoqués (pas seulement le token courant) ;
   - `firebase_uid`, `mobile`, `email`, `username` libérés/anonymisés sans violer longueurs de colonnes, unicité ou contraintes NOT NULL ; fait dans une transaction ;
   - `device_tokens` effacés ;
   - `CheckStatus` bloque les sessions d'un compte `is_deleted` (Driver et User, et côté web si concerné) ;
   - les recherches à l'inscription (`FirebaseAuthController` Driver et User, inscription classique API et web, endpoints de vérification du numéro) autorisent une réinscription immédiate avec exactement le même numéro et le même Firebase UID ;
   - pas de fuite : l'ancien compte anonymisé ne peut plus se connecter, l'historique courses/paiements reste lié.
3. **Admin véhicules non vérifiés** : `vehicleUnverified` liste `vv != Status::VERIFIED` (donc `0` et `2`) ; `vehicleVerifyPending` liste toujours seulement `vv = 2` ; les compteurs barre latérale / tableau de bord correspondent à ces listes.
4. **`rider_rules.url`** : migration nullable `url` (longueur 500) avec `down()` correct ; `$fillable` ; validation stricte `http`/`https` uniquement (rejet de `javascript:`, `data:`, `vbscript:`, `file:`, URL sans schéma, contournements par casse/espaces) ; vues Blade échappées avec `{{ }}` (pas de `{!! !!}` sur l'URL) ; l'API Driver expose `url`.

## Étape 2 — Sécurité et régressions
- Secrets en dur, canaris écrits en littéral, journaux qui exposent des données personnelles.
- Régressions possibles sur les fichiers modifiés hors des 4 points, changements de dépendances, migrations destructrices.
- Qualité des nouveaux tests : testent-ils vraiment le comportement (réinscription même numéro, rejet `javascript:`, liste `vv` 0 et 2) ?

## Étape 3 — Suite complète de tests
Lance toute la suite PHPUnit (`cd core && php artisan test` ou `vendor/bin/phpunit`, selon ce qui marche) et rapporte les nombres exacts : tests, assertions, échecs, erreurs, ignorés. Si la suite ne peut pas tourner, donne la sortie d'erreur exacte.

## Étape 4 — Rapport
Écris `/tmp/task_done.md` dont la **toute première ligne** est exactement :
- `VERDICT: PASS` seulement si 0 bloquant, 0 fichier parasite à nettoyer, et toute la suite passe ;
- sinon `VERDICT: FAIL`, suivi de la liste exacte des bloquants avec `fichier:ligne` et des fichiers parasites à nettoyer.

Ensuite : résultats des tests (chiffres exacts), constat par correctif (1 à 4), sécurité, fichiers parasites, et HEAD SHA revu. Puis arrête-toi.
