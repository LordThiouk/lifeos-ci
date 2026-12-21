# Tâche ciblée : supprimer le doublon des deux icônes utilisateur pendant `search driver` (`Galass_Rider`)

## Problème signalé
Sur `Galass_Rider`, pendant la recherche de chauffeur (**search driver**), **deux icônes utilisateur** s'affichent sur la carte en même temps.

## Objectif strict (uniquement ce bug)
1. Rechercher dans `Galass_Rider` l'écran / widget / controller de recherche de chauffeur (`search driver`, `SearchingDriver`, `DriverSearch`, `myLocationEnabled`, marqueurs `user` / `pickup` / `currentLocation` / overlay centré sur la carte).
2. Identifier exactement d'où viennent les deux icônes utilisateur affichées simultanément (par exemple : double `Marker` pickup/user, ou `Marker` user + widget overlay / `myLocationEnabled: true`, ou animation radar + marqueur carte).
3. Corriger proprement pour qu'une **seule** icône utilisateur s'affiche pendant la recherche de chauffeur, sans casser l'affichage hors recherche de chauffeur. Diff minimal et propre (ne pas toucher aux autres bugs multi-stop).
4. **3 éléments obligatoires hors ISA** :
   - Ajouter une ligne dans `CHANGELOG.md` (quoi, pourquoi).
   - Mettre à jour le fichier `docs/CODEMAPS/<module>.md` concerné si le flux de recherche de chauffeur y est documenté.
   - Ajouter au moins un test ciblé (Dart unit/widget test) qui verrouille l'unicité de l'icône utilisateur pendant la recherche de chauffeur.
5. Commiter sur `fix/rider-search-driver-dup-icon` (`fix(map): avoid duplicate user icon while searching for driver`) et pousser la branche.
6. Écrire `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}` avec la cause racine exacte (fichier:ligne), le correctif et le test ajouté.