# Revue de code pré-merge — Galass_backend PR #43 (monotonie distance multi-arrêts)

Tu es le relecteur indépendant (code + sécurité + qualité) avant fusion de la PR : https://github.com/LordThiouk/Galass_backend/pull/43
- Branche de la PR : `fix/multistop-fare-monotonicity-20261230`, head `188542e42830423cbd28700edcc687c5a48cd790`.
- Base : `main`, `ac11264ae42f65e604c9028d4e3ac3c3f24edaa2`.
- Tu travailles sur la branche de revue séparée `verify/backend-pr43-fare-mono`, créée depuis ce même head.
- Run d'origine (correctif) : LordThiouk/lifeos-ci run 52800905172. Ne prends pas son rapport comme preuve suffisante : rejoue toi-même.

## Lecture seule — priorité sur le préambule
**NE MODIFIE AUCUN FICHIER DU DÉPÔT. AUCUN COMMIT, PUSH, MERGE NI COMMENTAIRE SUR LA PR.** Ces consignes remplacent celles du préambule. Fichiers temporaires uniquement dans `/tmp`. Pas de secret, pas d'accès VPS ni SSH. Avant de terminer, `git status --porcelain` doit être vide ; restaure seulement les changements locaux incidents.

## Points à vérifier
Vérifie d'abord `git rev-parse HEAD` et signale tout écart avec le head attendu.
Lis en entier `git diff ac11264ae42f65e604c9028d4e3ac3c3f24edaa2...188542e42830423cbd28700edcc687c5a48cd790`, avec `git diff --stat` et `git log --oneline ac11264ae42f65e604c9028d4e3ac3c3f24edaa2..188542e42830423cbd28700edcc687c5a48cd790`.

1. **Conformité au prompt d'origine** (annexe ci-dessous, source `prompts/fix-galass-multistop-prix-monotonie.md`) :
   - Correctif minimal dans `RideService::resolveSegmentMapData` : quand des arrêts sont présents, appel distance directe + `max(somme segments, directe)` ; durée alignée si la directe gagne ; repli sur la somme + log sans secret si l'appel direct échoue.
   - Pas de passage à Directions API, pas de supplément par arrêt, pas de changement de tarif unitaire, pas de correctif Rider (hors scope).
2. **TDD strict** : rejoue toi-même.
   - ROUGE avant correctif : dans une copie sous `/tmp` (ex. `git archive ac11264ae42f65e604c9028d4e3ac3c3f24edaa2 | tar -x -C /tmp/review-base`), copie uniquement le nouveau test `MultiStopFareMonotonicityTest.php` depuis le head, lance `php vendor/bin/phpunit tests/Feature/MultiStop/MultiStopFareMonotonicityTest.php` → doit échouer sur le cas 4,28 < 4,36. Donne la sortie exacte.
   - VERT après correctif : sur le head, même commande → OK. Puis la suite MultiStop + intégrations concernées (comme le rapport d'origine) → 0 échec. Donne les nombres exacts.
   - Vérifie que le test n'a pas été affaibli entre le commit rouge `6a3963a77e32e47eb51e18416a3b06dd33e5fc7b` et le head (`git diff 6a3963a77e32e47eb51e18416a3b06dd33e5fc7b 188542e42830423cbd28700edcc687c5a48cd790 -- core/tests/Feature/MultiStop/MultiStopFareMonotonicityTest.php`).
   - Les tests existants mis à jour pour le 4e appel HTTP (`MultiStopFareTest`, Create/Detail/Dispatch, MultiStopRideIntegration) : la séquence `Http::fake` est-elle correcte ? Un cas de détour réel (10 km) n'est-il pas tronqué ?
3. **Documentation** : ligne `CHANGELOG.md` (quoi, pourquoi, ref PR/branche) ; `docs/CODEMAPS/ride_fare.md` exact (chaîne + invariant) ; précision `docs/API_MULTI_STOP.md` cohérente.
4. **Fichiers inutiles** : aucun prompt, rapport temporaire, journal, secret. `git diff --check`.
5. **Risques** : +1 appel Google Distance Matrix par devis multi-arrêts (acceptable ?) ; échec de l'appel direct (repli) ; course de requêtes Rider hors scope — signale-la comme non bloquante / hors PR.

## Recherches
Exclus `node_modules`, `vendor`, `.git`, `dist`, `build`, `storage` de chaque recherche. Arrête-toi après deux passes vides. Ne liste pas toutes les branches distantes. Redirige les longues sorties vers `/tmp`.

## Livrable obligatoire
Écris `/tmp/task_done.md` en une seule fois à la fin :
- Ligne 1 : `{"status":"pass"}` si APPROVE, ou `{"status":"fail"}` si REQUEST_CHANGES.
- Ligne 2 : `VERDICT: APPROVE` ou `VERDICT: REQUEST_CHANGES`.
- Ensuite en français : SHA vérifié, verdict, chaque exigence avec résultat, preuves ROUGE et VERT (commandes + sorties exactes), CHANGELOG/CODEMAPS, fichiers inutiles, problèmes bloquants et non bloquants (fichier, ligne, correction). Contenu complet.
Termine immédiatement après `/tmp/task_done.md`.

---

## Annexe — prompt d'origine (référence revue uniquement)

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
