# Correctif test Driver PR #30 — image_error_fallback_test

## Contexte
- Dépôt : LordThiouk/Galass_Driver
- Branche de travail : fix/crashlytics-ota-driver-20261219 (PR #30, brouillon). Ne jamais pousser sur main, ne jamais fusionner.
- Sur cette branche, `flutter analyze --no-fatal-infos --no-fatal-warnings` passe (0 erreur) et `flutter test` passe 692 tests sur 693 (run galass-ci 50549340183, Flutter 3.44.9).

## Seul échec
- Fichier : test/presentation/components/image_error_fallback_test.dart, ligne 28
- Nom du test : "invalid registration photo shows fallback without crashing"
- Erreur :
  Expected: exactly one matching candidate
  Actual: Found 0 widgets with icon "IconData(U+0E497)"   (Icons.person_outline)

## Objectif
1. Diagnostiquer la cause exacte en lisant registration_photo_field.dart et test/presentation/components/image_error_fallback_test.dart. Comprendre en particulier comment Image.file, errorBuilder, tester.runAsync et le décodage d'une image invalide se comportent dans flutter_test (le décodage réel est asynchrone ; un simple pump() peut ne pas laisser l'erreur remonter jusqu'à errorBuilder).
2. Corriger proprement pour que le fallback d'image invalide fonctionne réellement et que le test passe sous Flutter 3.44.9. Ne pas affaiblir le test pour qu'il passe sans vérifier le fallback ; le test doit échouer si le fallback ne s'affiche pas.
3. Garder des changements 100 % Dart, compatibles patch OTA Shorebird (aucun changement natif, asset ou dépendance).
4. Mettre à jour CHANGELOG.md (quoi, pourquoi, PR #30) si pertinent.
5. Si flutter/dart est disponible, lancer flutter analyze --no-fatal-infos --no-fatal-warnings et flutter test ; sinon, le dire explicitement et ne rien inventer.
6. Lancer gitleaks sur la branche si disponible.
7. Commiter et pousser sur fix/crashlytics-ota-driver-20261219 uniquement. Jamais sur main. Ne pas fusionner la PR.

## Compte rendu
Donne la cause racine, les fichiers modifiés, le résultat réel des commandes lancées, et ce qui reste non prouvé.
