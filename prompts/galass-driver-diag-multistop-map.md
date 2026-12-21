# Tâche LECTURE SEULE : documenter comment `Galass_Driver` gère la carte et les itinéraires en mode multi-stop

## Contrainte absolue
- **LECTURE SEULE** : ne modifie aucun fichier du dépôt, ne fais aucun commit.
- Écris uniquement `/tmp/task_done.md` en commençant exactement par `{"status":"pass"}`.

## Objectif
Rechercher dans `Galass_Driver` tout le code lié à l'affichage des itinéraires / polylines / marqueurs / caméra sur la carte pendant une course **multi-stop** (et l'ordre des tronçons : vers pickup, vers stop 1, vers stop 2, vers destination finale).

Réponds de façon concise, factuelle et sourcée (fichiers + numéros de lignes + noms de méthodes/widgets/états) dans `/tmp/task_done.md` sur :
1. **Quels itinéraires / polylines sont affichés** à chaque phase d'une course multi-stop dans `Galass_Driver` (seulement le tronçon actif ? ou actif + suivants différenciés ? comment sont masqués/supprimés les tronçons terminés ou non actifs ?).
2. **Comment la cible courante (next stop / active leg)** est déterminée à partir du modèle de course / liste de stops (`stops`, `current_stop`, statuts `pending`/`arrived`/`completed`, etc.).
3. **Comment les marqueurs et le cadrage caméra (`CameraUpdate.newLatLngBounds`)** sont gérés pendant un trajet multi-stop.
4. **Résumé actionnable en 5–8 lignes** pour reproduire exactement cette logique côté `Galass_Rider`.