# Tâche : galass-pr0-test — PHPUnit uniquement, aucune écriture

Dépôt : LordThiouk/Galass_backend
Branche déjà poussée (ne pas en changer) : `fix/pr0-staging-code-to-integration-20261130` (PR draft #25 vers `integration/ms-lot-20261129`).

## Objectif
Lancer uniquement le test PHPUnit `core/tests/Feature/Api/E2eKycAdminHelperTest.php` et rapporter le résultat. Aucune autre action.

## Interdit
- Aucune modification de fichier suivi, aucun commit, aucun push, aucun force-push, aucun merge.
- Jamais de push sur main/master. Aucune suppression de branche. Aucun déploiement.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build` et les dossiers vendored (`rg --glob '!node_modules' --glob '!.git'`). Arrête-toi après deux recherches vides.

## Marche à suivre
1. Vérifie le SHA courant : `git rev-parse HEAD` et `git status` (working tree propre, branche ci-dessus).
2. Depuis le dossier `core/` (là où se trouvent `phpunit.xml` et `composer.json`), lance uniquement ce fichier :
   `./vendor/bin/phpunit tests/Feature/Api/E2eKycAdminHelperTest.php`
   Si `vendor/` est incomplet, tu peux installer les dépendances en local sans modifier les fichiers suivis et sans commit (`composer install` dans `core/` si besoin). Ne touche pas à `composer.lock`.
3. Ne lance pas la suite complète. Ne lance aucun autre test.

## Rapport final (obligatoire)
- SHA testé (40 caractères)
- commande exacte
- nombre de tests et d'assertions (ex. « 6 tests, 29 assertions »)
- verdict : VERT ou ROUGE
- si rouge : le nom du test en échec et le message d'erreur, sans secret
- confirmation : aucun fichier modifié, aucun commit
