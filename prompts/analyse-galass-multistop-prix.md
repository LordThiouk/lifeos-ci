# Analyse (lecture seule) — prix et distance des courses multi-arrêts Galass

## Constat de Papa (30/12/2026, captures de l'app Rider, Dakar)
Même départ (116 Rue GIB 63, Dakar), même destination (Hôpital Principal de Dakar, Avenue Nelson Mandela).
- Sans arrêt : 4,36 km. Économie 1 310 CFA, Confort 1 525, De Luxe 1 745, Livraison 2 roues 1 090, Galass cargo 6 545.
- Avec 2 arrêts (Arrêt 1 : RTS - Radio Télévision Sénégalaise ; Arrêt 2 : Ministère des Affaires Étrangères Annexe 2) : 4,28 km. Économie 1 285, Confort 1 500, De Luxe 1 715.
Le tarif au km est cohérent (~300/350/400 CFA/km), mais la distance BAISSE quand on ajoute 2 arrêts, et aucun supplément par arrêt n'apparaît. Attendu : la distance d'un trajet avec arrêts ≥ distance directe, et la règle métier des arrêts (supplément, attente) appliquée si elle existe.

## Dépôts
- Dépôt cible : Galass_backend, branche `analyse/multistop-prix-20261230` (créée depuis `main` ac11264ae42f65e604c9028d4e3ac3c3f24edaa2).
- Dépôt supplémentaire : Galass_Rider (`main` 4f6377ab55e20c7726d509d733aebbe82f9674ca), pour savoir comment l'app envoie l'origine, les arrêts et la destination et affiche le prix et les km.
- Consulte aussi, si présents, l'ISA multistop (`MEMORY/WORK/20261006-galass-regression-multistop/ISA.md` côté backend, `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` côté Rider) et `docs/CODEMAPS/` pour la règle métier attendue.

## Lecture seule — priorité sur le préambule
**NE MODIFIE AUCUN FICHIER. AUCUN COMMIT, PUSH, MERGE NI COMMENTAIRE.** Ces consignes remplacent celles du préambule. Fichiers temporaires uniquement dans `/tmp`. Pas de secret, pas d'accès VPS ni SSH, pas d'appel à l'API Google Maps réelle ni à un serveur (pas de clé). Avant de terminer, `git status --porcelain` doit être vide ; restaure seulement les changements locaux incidents.

## À faire
1. Trouve le chemin complet de l'estimation de prix : appel de l'app Rider (écran « Sélectionnez un service », ajout d'arrêt), route et contrôleur backend, service de calcul de distance (Directions/Distance Matrix ou formule), calcul du prix par service (base, prix/km, minimum, éventuel supplément par arrêt), et ce qui est renvoyé/affiché comme « kilomètres ».
2. Explique précisément pourquoi la distance avec 2 arrêts peut être plus petite que sans arrêt. Hypothèses à confirmer ou réfuter avec fichier et ligne : arrêts ignorés, ordre des points mélangé (destination traitée comme un arrêt, dernier arrêt traité comme destination), seule une portion du trajet comptée, distance à vol d'oiseau, `optimize:true`/waypoints réordonnés, paramètres `waypoints` mal formés, cache d'estimation, l'app qui n'envoie pas les arrêts à l'estimation, ou l'app qui recalcule localement.
3. Vérifie si une règle de supplément par arrêt existe (config, ISA, admin, base) et si elle est appliquée à l'estimation et au prix final de la course. Compare estimation affichée vs prix enregistré à la création de la course et à la fin de course.
4. Écris un test rouge qui reproduit le défaut, uniquement dans `/tmp` (copie du dépôt sous `/tmp`), avec un faux service de distance (aucun appel réseau) ; lance-le et donne la sortie exacte (rouge). Ne corrige rien dans le dépôt. Si un test rouge n'est pas faisable, dis pourquoi.
5. Propose le correctif minimal (fichiers, lignes, pseudo-diff), le test qui le verrouille, la ligne CHANGELOG et la mise à jour `docs/CODEMAPS/<module>.md` attendues.

## Recherches
Exclus `node_modules`, `vendor`, `.git`, `dist`, `build`, `.dart_tool`, `ios/Pods`, `storage` de chaque recherche. Arrête-toi après deux passes vides. Ne liste pas toutes les branches distantes. Redirige les longues sorties vers `/tmp` et lis-les de façon ciblée.

## Livrable obligatoire
Écris le rapport complet dans **`/tmp/task_done.md`**, en une seule fois, quand l'analyse est terminée.
- Ligne 1 exactement : `{"status":"pass"}` si la cause est trouvée avec preuve (fichier, ligne, test rouge ou raisonnement vérifié), sinon `{"status":"fail"}`.
- Ligne 2 : `CAUSE: TROUVEE` ou `CAUSE: NON TROUVEE`.
- Ensuite, en français simple : SHA vérifiés, chemin du calcul (app → backend → distance → prix), cause avec fichier et ligne, preuve (test rouge et sortie exacte), règle de supplément par arrêt (existe ou non, appliquée ou non), correctif proposé, risques, ce qui reste incertain. Contenu complet, pas un résumé.
Termine immédiatement après avoir écrit `/tmp/task_done.md`.
