# Correctif — distance multi-arrêts jamais inférieure à la distance directe (Galass_backend)

## Contexte (Papa, 30/12/2026)
Captures Rider, Dakar : même départ (116 Rue GIB 63) → Hôpital Principal.
- Sans arrêt : 4,36 km, Économie 1 310 CFA.
- Avec 2 arrêts (RTS, Ministère Affaires Étrangères Annexe 2) : 4,28 km, Économie 1 285 CFA.
Ajouter des arrêts ne doit jamais faire baisser la distance ni le prix.

## Cause (analyse run 52791535829, rapport déjà validé)
`RideService::resolveSegmentMapData` (`core/app/Services/Rider/RideService.php` ~669-702) additionne des réponses Google Distance Matrix **segment par segment**, sans borne. La somme peut être < distance directe pickup→destination. Aucun supplément par arrêt n'est attendu (BUGS.md MS-5 / ISA V2.1 différée) — **ne pas** en ajouter.

Cause secondaire Rider (course de requêtes `getRideFare`) : **hors scope de ce job**. Ne touche pas Galass_Rider.

## Dépôt cible
- `LordThiouk/Galass_backend`, branche `fix/multistop-fare-monotonicity-20261230` (créée depuis `main` ac11264ae42f65e604c9028d4e3ac3c3f24edaa2).
- **Ne fusionne pas**, ne pousse pas sur `main`/`master`, pas de déploiement, pas de commentaire hors PR.

## Correctif minimal à appliquer
Dans `resolveSegmentMapData`, quand il y a des arrêts préparés (`$preparedStops` non vide) :
1. Après la boucle des segments, appeler aussi `getGoogleMapData` pour la distance **directe** pickup → destination.
2. Si cet appel réussit, poser `$totalDistance = max($totalDistance, $direct['distance'])` (et idéalement aligner la durée retenue de façon cohérente si le code le permet sans élargir le scope).
3. Si l'appel direct échoue, garder la somme des segments (comportement actuel) et logger sans secret.

Ne change pas le contrat Distance Matrix segmenté en Directions API. Ne touche pas aux tarifs unitaires ni aux suppléments.

## TDD strict (obligatoire)
1. **D'abord** écrire un test Feature (ex. `core/tests/Feature/MultiStop/MultiStopFareMonotonicityTest.php` ou groupe dans `MultiStopFareTest.php`) avec `Http::fake` (aucun réseau) :
   - Cas A (repro bug) : distance directe 4360 m ; 3 segments 1400+1400+1480 = 4280 m → **après correctif** `data.distance` doit être **≥ 4.36** (et idéalement égal à 4.36).
   - Cas B (détour réel) : segments 5+3+2 km = 10 km, direct 4 km → distance reste **10** (`max` ne doit pas tronquer un vrai détour). Le test existant `MultiStopFareTest` doit rester vert.
2. Lancer phpunit **avant** le fix → prouver **ROUGE** (sortie exacte dans le rapport).
3. Implémenter le correctif minimal.
4. Relancer phpunit → prouver **VERT** + tous les tests MultiStop concernés passent (sortie exacte).

## 3 éléments PR obligatoires (règle Papa 17/12)
1. Ligne dans `CHANGELOG.md` : quoi, pourquoi, référence PR (ex. `fix(multistop): distance avec arrêts >= distance directe (borne max sur somme Distance Matrix)`).
2. Créer ou mettre à jour `docs/CODEMAPS/ride_fare.md` (ou module équivalent si déjà nommé) documentant : `findFareAndDistance` → `getFareAndRouteData` → `validateStops` → `resolveSegmentMapData` → `getGoogleMapData` → `calculateFare`, et l'invariant `avec arrêts >= directe`.
3. Le test ciblé ci-dessus.

## Processus git
- Commits WIP `wip: <étape>` après chaque sous-étape (test rouge, fix, changelog/codemap, PR).
- Ouvre une **PR draft** `fix/multistop-fare-monotonicity-20261230` → `main`, **sans merger**.
- Pas de fichiers temporaires, prompts, ni secrets dans le dépôt. Exclus `node_modules`, `vendor`, `.git`, `dist`, `build`, `storage` des recherches. Arrête-toi après deux passes vides.

## Livrable obligatoire
Écris `/tmp/task_done.md` en une seule fois à la fin :
- Ligne 1 : `{"status":"pass"}` si test rouge prouvé, fix vert, CHANGELOG + CODEMAPS + PR draft ouverts ; sinon `{"status":"fail"}`.
- Ligne 2 : `VERDICT: DONE` ou `VERDICT: BLOCKED`.
- Ensuite en français : SHA de branche, URL PR, preuves ROUGE puis VERT (commandes + sorties), fichiers/lignes touchés, résumé du correctif, risques. Contenu complet.

Termine immédiatement après `/tmp/task_done.md`.
