# Tâche ciblée : corriger la carte qui ne s'affiche pas quand on ajoute un stop en recherche multi-stop (`Galass_Rider`)

## Problème signalé
Sur `Galass_Rider`, pendant la recherche / saisie d'une course multi-stop, quand l'utilisateur ajoute un stop, **la carte ne s'affiche pas** (ou ne se positionne pas / reste masquée ou vide).
Pistes repérées précédemment (à vérifier dans le code réel, ne pas supposer) : `getCurrentPosition` non lancé en mode ajout de stop (caméra initiale bloquée ou hors zone), ou régression liée au commit `c6b76b32`, ou condition de visibilité/layout de `GoogleMap` dans l'écran d'ajout de stop / recherche de destination.

## Objectif strict (uniquement ce bug)
1. Trouver l'écran/controller exact de recherche multi-stop et d'ajout d'un stop dans `Galass_Rider`, ainsi que `git show c6b76b32 --stat` si pertinent.
2. Identifier la cause racine exacte qui empêche la carte de s'afficher lors de l'ajout d'un stop.
3. Corriger proprement la cause racine avec un diff minimal et propre (ne pas toucher aux autres bugs : tronçons de course active ni icône user pendant search driver).
4. **3 éléments obligatoires hors ISA** :
   - Ajouter une ligne dans `CHANGELOG.md` (quoi, pourquoi).
   - Mettre à jour le fichier `docs/CODEMAPS/<module>.md` concerné si le flux de recherche multi-stop y est documenté (sinon le noter dans `/tmp/task_done.md`).
   - Ajouter au moins un test ciblé (Dart unit/widget test) qui verrouille la règle corrigée.
5. Vérifier la syntaxe / cohérence du code (lancer `flutter test` sur le test ajouté si `flutter` est présent, sinon le noter honnêtement dans `/tmp/task_done.md`).
6. Commiter sur `fix/rider-add-stop-map` (`fix(multistop): show map when adding a stop during search`) et pousser la branche.
7. Écrire `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}` avec la cause racine exacte (fichier:ligne), le diff résumé et les tests ajoutés.