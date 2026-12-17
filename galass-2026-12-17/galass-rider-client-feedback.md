# Tâche : retours client Galass Rider — 2 correctifs, ZÉRO régression

Dépôt : `LordThiouk/Galass_Rider` — branche de travail : `fix/client-feedback-2026-12-17` (créée depuis `main` @ 41ea1c74).
Travaille UNIQUEMENT sur cette branche. Ne pousse jamais sur `main`/`master`, pas de force push.

## Règles de travail (preflight)
- Flutter **3.44.8 uniquement**. Ne mets JAMAIS Flutter à jour, ne change pas de version, ne touche pas à la config native.
- Dans chaque `rg`, `grep`, `find` ou glob, exclus `node_modules`, `.git`, `build`, `.dart_tool`, `ios/Pods` et les dossiers vendorisés (ex. `rg --glob '!build' --glob '!.dart_tool'`). Arrête une recherche après deux passes vides.
- Fais un commit `wip: <étape>` après chaque sous-étape terminée et au moins toutes les 20 minutes, puis pousse sur `fix/client-feedback-2026-12-17`. Le job est limité à 28 minutes : avance par étapes reprenables.
- N'écris aucun secret ni fausse clé en dur.
- Si une commande est refusée, ne contourne pas : note-le dans le compte rendu.

## Correctif 1 — Retirer le champ code postal (zip) côté Rider
Fichiers :
- `lib/presentation/screens/auth/profile_complete/profile_complete_screen.dart` (champ zip vers les lignes 259-273)
- `lib/presentation/screens/edit_profile/edit_profile_screen.dart` (champ zip vers les lignes 231-248)

À faire :
- Supprimer l'affichage du champ code postal sur les deux écrans.
- Garder la chaîne de focus propre : le champ précédent doit pointer vers le champ suivant réel (pas vers `zipCodeFocusNode` supprimé), sans erreur ni champ sauté.
- Rester compatible avec l'API : ne casse pas l'envoi du profil. Si le contrôleur envoie `zip`, garde le comportement existant (valeur vide ou valeur déjà chargée) sans planter. Ne supprime pas de contrôleur/FocusNode/chaîne de traduction si d'autres fichiers les utilisent ; vérifie avec `rg` avant toute suppression.
- Ne touche pas au backend.
- Les tests existants liés au profil (`test/presentation/screens/auth/profile_complete/profile_complete_prefill_test.dart`, `test/unit/profile_complete_controller_test.dart`, etc.) doivent continuer à passer. Si un test existant vérifie explicitement la présence du champ zip, adapte-le au nouveau comportement attendu (champ absent) et explique-le dans la PR.

## Correctif 2 — Piège de scroll imbriqué dans RideServiceSection (bouton « Trouver un chauffeur » difficile d'accès)
Inspecte :
- `lib/presentation/screens/home/home_screen.dart`
- `lib/presentation/screens/home/widgets/home_body.dart`
- `lib/presentation/screens/home/section/ride_service_section.dart`
- `lib/presentation/screens/home/section/ride_create_form.dart`

Constat actuel (vérifié) : dans `ride_service_section.dart`, un `ListView.builder` vertical avec `shrinkWrap: true` et `physics: const BouncingScrollPhysics()` est placé dans un `ConstrainedBox`/`maxHeight: 500` (vers les lignes 56-60), lui-même à l'intérieur du `SingleChildScrollView` de l'accueil. Ce scroll vertical imbriqué capture le glissement du doigt et repousse le bouton « Trouver un chauffeur » (`MyStrings.findDriver`) hors de portée sur mobile.

À faire :
- Supprimer le conflit de scroll vertical imbriqué : `shrinkWrap: true` + `physics: const NeverScrollableScrollPhysics()` (et retirer ou neutraliser la contrainte qui crée une zone scrollable interne), ou garder la liste des services compacte sans conteneur de scroll vertical qui capture les gestes.
- L'accueil doit défiler d'un seul bloc, et le bouton « Trouver un chauffeur » de `RideCreateForm` doit être facile à atteindre et à toucher sur petit écran (375x667 et 390x844).
- Garde l'ordre, la sélection et l'affichage des services identiques (voir `test/presentation/screens/home/bridge1_service_order_test.dart`).
- Ne touche PAS à la logique multi-stops.

## Anti-régression et tests (obligatoire)
Ajoute des tests widget qui couvrent LES DEUX correctifs :
1. Le champ code postal est absent sur `profile_complete_screen` et sur `edit_profile_screen`.
2. `RideServiceSection` n'a plus de scroll vertical imbriqué (`NeverScrollableScrollPhysics` + `shrinkWrap: true`, aucune liste verticale scrollable interne), et en faisant défiler l'accueil sur un viewport mobile (375x667 et/ou 390x844) on atteint et on peut toucher le bouton « Trouver un chauffeur ».
Si monter l'écran complet est trop coûteux en mocks, teste le widget concerné avec un harnais réaliste et explique la limite dans la PR. N'invente aucun résultat.

Lance ensuite :
- `flutter analyze` → DOIT donner 0 issue.
- `flutter test` → TOUS les tests existants + les nouveaux DOIVENT passer.
Attention aux goldens (`test/goldens/rider/`, dont `accueil.png` et `choix_service.png`) : si un golden change à cause du correctif 2, regarde la différence réelle ; ne régénère un golden que si le changement est exactement l'effet voulu, et explique-le dans la PR. Ne supprime ni ne désactive aucun test pour le faire passer.

## Périmètre strict — interdit de modifier
- `ios/`, `android/`, UIScene
- `pubspec.yaml`, `pubspec.lock`
- la logique multi-stops
- `.github/workflows`
- tout fichier hors sujet.

## Livraison
1. Commits propres, poussés sur `fix/client-feedback-2026-12-17`.
2. Ouvre une PR vers `main` (ou mets à jour la PR existante de cette branche) avec : résumé clair des 2 correctifs, fichiers modifiés, et la sortie exacte de `flutter analyze` et de `flutter test` (nombre de tests passés/échoués). Ne fusionne pas.
3. Dans ton message final, donne : l'URL de la PR, le SHA poussé, le résultat exact de `flutter analyze` et de `flutter test`, et tout point restant.
