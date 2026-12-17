# Tâche : nettoyage PR #39 — LordThiouk/Galass_backend (branche fix/client-feedback-2026-12-17)

Tâche courte et ciblée. Ne fais rien d'autre que ce qui suit.

## 1. Supprimer les 2 images parasites
Le commit `aba6a7f8` (wip) a ajouté par erreur 2 images générées par un test :
- `core/assets/images/driver/6b23f107d36a81797517575.jpg`
- `core/assets/images/driver/6b23f16e568ff1797517678.jpg`

Supprime-les avec `git rm`. Vérifie d'abord qu'aucun code ni test du dépôt ne les référence (recherche avec `rg --glob '!vendor/**' --glob '!.git/**' --glob '!node_modules/**'` ; arrête-toi après deux recherches vides). Si l'une est référencée, ne la supprime pas et explique-le dans task_done.

## 2. Suite de tests complète
Lance la suite PHPUnit complète (`php artisan test` ou `vendor/bin/phpunit`, depuis `core/` si c'est là que se trouve artisan).
- Vérifie que TOUS les tests passent (368 ou plus), 0 échec, 0 erreur.
- Juste après, lance `git status --porcelain`. Si un test a laissé de nouveaux fichiers `.jpg` non suivis dans `core/assets/images/driver/`, trouve le test fautif et ajoute un nettoyage (`tearDown` ou `unlink` des fichiers créés par le test) ; sinon supprime ces fichiers avant de committer. Relance la suite et `git status --porcelain` jusqu'à ce que l'arbre soit 100 % propre.
- Si un test échoue à cause d'un des 4 correctifs déjà livrés, corrige le minimum nécessaire et explique-le. Sinon, ne touche à AUCUN des 4 correctifs (noms Firebase, suppression de compte, véhicules non vérifiés, URL des règles).

## 3. Commit
Committe UNIQUEMENT ce nettoyage sur `fix/client-feedback-2026-12-17` (message : `chore: retirer les images de test parasites (PR #39)`). Jamais de push, jamais main/master. N'ajoute aucun compte rendu, prompt ou fichier temporaire au commit.

## 4. Compte rendu
Écris `/tmp/task_done.md` avec :
- 1re ligne : `{"status":"pass"}` ou `{"status":"fail"}`
- le SHA du commit de nettoyage
- les chiffres exacts PHPUnit (tests, assertions, échecs, erreurs)
- la sortie exacte de `git status --porcelain` après les tests
- la liste des fichiers supprimés / modifiés
Puis arrête-toi.
