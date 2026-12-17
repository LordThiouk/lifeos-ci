# Galass_Driver — retours client du 17/12/2026 (5 correctifs, zéro régression)

Dépôt : `LordThiouk/Galass_Driver`. Branche de travail : `fix/client-feedback-2026-12-17` (créée depuis `main`).
Langue de l'app : français. Objectif : corriger 5 retours du client sans casser rien d'existant.

## Règles absolues
- Flutter **3.44.8** uniquement. Ne JAMAIS mettre à jour Flutter, les dépendances ou le SDK.
- Ne PAS toucher à `ios/`, `android/`, `pubspec.yaml`, `pubspec.lock`, `.github/workflows`, UIScene.
- Périmètre strict : ne modifier que les fichiers nécessaires aux 5 correctifs + les tests.
- Ne jamais afficher de secrets. Ne pas inventer de résultats : rapporte la sortie réelle des commandes.
- Commit propre, push sur `fix/client-feedback-2026-12-17`, ouvrir une PR vers `main` (ou mettre à jour la PR existante).

## Correctif 1 — Préremplir nom/prénom sur « Compléter le profil » (ne pas redemander deux fois)
- Le chauffeur saisit déjà `firstname`/`lastname` dans `lib/presentation/screens/auth/registration/widget/registration_form.dart`, mais l'écran suivant les redemande vides.
- Faire en sorte que ces valeurs arrivent dans `lib/data/controller/account/profile_complete_controller.dart` (via les arguments/le stockage local de l'inscription, et/ou via le profil chauffeur renvoyé par le backend) et préremplir `firstNameController` et `lastNameController` sur `lib/presentation/screens/auth/profile_complete/profile_complete_screen.dart`, comme le fait déjà Galass_Rider.
- Les champs restent modifiables ; la validation « obligatoire si vide » reste.
- Ne pas écraser une saisie de l'utilisateur avec une valeur vide.

## Correctif 2 — Photo de profil chauffeur : caméra uniquement
- Sur `lib/presentation/screens/auth/profile_complete/widget/registration_photo_field.dart` / `profile_complete_screen.dart` et sur `edit_profile_screen.dart` (et son widget `lib/presentation/screens/edit_profile/widget/profile_image.dart`), retirer l'option galerie / upload de fichier pour la **photo de profil du chauffeur**. Garder uniquement la prise de photo par caméra (« Prendre une photo », via `capturePhoto` / caméra).
- Garder l'upload de fichiers intact pour les documents KYC et véhicule (permis, assurance, carte grise, etc.).
- Attention : le test existant `test/presentation/auth/registration_photo_test.dart` contient « le champ photo propose la caméra et la galerie ». Si ce test vise la photo de profil, adapte-le à la nouvelle exigence (caméra seule, galerie absente) et explique ce changement dans la PR. Si un autre test existant attend la galerie pour la photo de profil, même traitement. Ne supprime aucun autre test.

## Correctif 3 — Retirer le code postal côté Driver
- Retirer le champ code postal et toute validation obligatoire côté client de `profile_complete_screen.dart` et `edit_profile_screen.dart`, ainsi que sa ligne d'affichage sur `lib/presentation/screens/profile/profile_screen.dart`.
- Garder la charge utile API rétrocompatible : envoyer une chaîne vide ou omettre le champ s'il est optionnel, sans casser contrôleur/modèle (`profile_complete_post_model.dart`, etc.).

## Correctif 4 — Boutons « Modifier » et « Supprimer » sur les documents choisis AVANT l'envoi
Concerne uniquement le formulaire avant envoi (le client a précisé : avant d'envoyer, il veut pouvoir remplacer ou supprimer son document).
- `lib/presentation/screens/kyc/widget/driver_verification_body.dart` + `lib/data/controller/driver_kyc_controller/driver_kyc_controller.dart`
- `lib/presentation/screens/kyc/widget/vehicle_verification_body.dart` + `lib/data/controller/vehicle_verification/vehicle_verification_controller.dart`
- Ajouter des méthodes explicites `removeFile(int index)` / `clearVehicleImage()` dans les contrôleurs (mettre `imageFile = null`, `selectedValue = ''`, appeler `update()`).
- Dès qu'un fichier est choisi pour un champ `model.type == 'file'`, ou qu'une photo de véhicule (`controller.imageFile != null`) est choisie, AVANT l'envoi : afficher deux boutons clairs et accessibles :
  - **Modifier** : rouvre `ImageSourceSheet` (`lib/presentation/components/bottom-sheet/image_source_sheet.dart`) pour choisir/prendre un autre fichier ;
  - **Supprimer** : efface le fichier choisi, le champ revient à l'état vide.
- Ne pas changer le comportement des dossiers déjà envoyés/validés côté backend.

## Correctif 5 — Lien cliquable (CGU) dans les « Règles »
- Ajouter `String? url` nullable à `lib/data/model/global/ride/ride_rulse_model.dart`, lu sans planter depuis `json['url']` (null si absent, null ou pas une chaîne).
- Dans les deux écrans qui affichent les règles, `lib/presentation/screens/kyc/widget/vehicle_verification_body.dart` et `lib/presentation/screens/vehicle_verification/widget/vahecle_alrady_veified_widget.dart` : si une règle a une `url` non vide commençant par `http://` ou `https://`, l'afficher avec un indice visuel de lien/icône et l'ouvrir dans le navigateur externe via `url_launcher` (déjà dans pubspec.yaml). Les règles sans `url` restent du texte simple. Refuser tout autre schéma (`javascript:`, `file:`, etc.).

## Anti-régression et tests (obligatoire)
Ajouter des tests widget/unitaires couvrant CHACUN des 5 correctifs :
1. `profile_complete_controller` préremplit nom/prénom depuis l'inscription / les données chauffeur.
2. Le champ photo de profil n'expose que la caméra (pas de bouton galerie/upload).
3. Le champ code postal est absent et « Modifier le profil » valide sans code postal.
4. Les formulaires KYC et véhicule permettent de remplacer et supprimer un fichier / une photo véhicule choisis avant l'envoi (le contrôleur remet l'état à vide, l'UI montre Modifier/Supprimer).
5. Le modèle de règle lit `url` sans planter (présent / null) et le widget gère une règle cliquable `https://` vs une règle simple sans URL.

Puis exécuter :
- `flutter analyze` : DOIT donner 0 issue.
- `flutter test` : TOUS les tests existants + les nouveaux DOIVENT passer.
Si un test existant échoue, corriger la cause sans désactiver ni supprimer de test (sauf adaptation justifiée du test galerie du correctif 2, expliquée dans la PR).

## Livrable
- Commit(s) poussé(s) sur `fix/client-feedback-2026-12-17`.
- PR vers `main` avec un résumé clair des 5 correctifs, la liste des fichiers modifiés, et la sortie exacte de `flutter analyze` et `flutter test`.
