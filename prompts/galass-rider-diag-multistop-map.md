# Tâche LECTURE SEULE : diagnostiquer deux bugs carte multi-stop sur `Galass_Rider`

## Contrainte absolue
- **LECTURE SEULE** : ne modifie aucun fichier du dépôt, ne fais aucun commit.
- Écris uniquement `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}`.

## Problèmes signalés par Papa
1. **Pendant la recherche / saisie multi-stop** : quand l'utilisateur ajoute un stop, **la carte ne s'affiche pas** (identifier l'écran/widget exact de recherche multi-stop, comment la carte est affichée ou masquée/remplacée quand on ajoute un stop, si un picker carte existe ou si le layout/visibility/height/condition masque la `GoogleMap`).
2. **Pendant une course multi-stop active** : **tous les itinéraires (tronçons) sont visibles en même temps** sur la carte (identifier les fichiers, providers/blocs/controllers et méthodes qui construisent les `Polyline` / `Set<Polyline>` et `Set<Marker>` pendant une course multi-stop).

## Livrable dans `/tmp/task_done.md`
Commence par `{"status":"pass"}`, puis donne pour chaque problème :
1. **Cause racine exacte** avec chemins de fichiers, numéros de lignes, widgets/méthodes et extraits courts.
2. **Flux complet** (de l'action utilisateur « ajouter un stop » jusqu'au rendu de la carte ; et de la réception de la course multi-stop jusqu'au dessin des polylines).
3. **Plan de correction minimal et propre** (fichiers à modifier, tests ciblés à ajouter, codemap à mettre à jour si existant).