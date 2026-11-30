# Tâche : galass-pr1 — test ISC-39 + fichiers EV, sans ISA

Dépôt : LordThiouk/Galass_backend
Branche déjà poussée (travaillée telle quelle) : `fix/pr1-isc39-test-ev-20261130`
Cette branche a été créée depuis `integration/ms-lot-20261129` (SHA `6fcea7ac3e9033b5f9fc9210e2ec5b9b018871bd`). Ne rebase pas, ne fusionne pas, ne force-push pas.

Source des ajouts : `origin/feat/multistop-e2e-2026-11-15` (fetch si besoin).

## Objectif
Apporter UNIQUEMENT :
1. le test `test_isc39_wire_contract_channel_event_envelope` (+ l'import `use Illuminate\Broadcasting\PrivateChannel;` s'il manque) dans `core/tests/Feature/MultiStop/MultiStopStopCompletedEventTest.php` ;
2. les fichiers EV absents de l'intégration, dans :
   - `MEMORY/WORK/20261006-galass-regression-multistop/_ephemeral/EV-local-20261128/`
   - `MEMORY/WORK/20261006-galass-regression-multistop/_ephemeral/EV-staging-20261127/`

Puis lancer PHPUnit sur ce fichier de test, et faire un seul commit.

## Interdit
- AUCUNE ligne de `MEMORY/**/ISA.md` (aucun ajout, aucune modification, aucun checkout de ces chemins).
- Aucun autre fichier de code que le test ci-dessus. Ne remplace pas le fichier de test entier par la version feat : sur l'intégration le fichier existe déjà ; il manque seulement le test ISC-39 (~66 lignes) et l'import `PrivateChannel`.
- Jamais de push sur main/master, jamais de force-push, jamais de merge, jamais de suppression de branche, jamais de déploiement.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging. Les fichiers EV peuvent en contenir : copie-les tels quels, ne les affiche pas dans le rapport.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build` et vendor. Arrête-toi après deux recherches vides.

## Marche à suivre
1. `git rev-parse HEAD` doit être le SHA d'intégration ci-dessus (ou un descendant uniquement constitué de tes commits sur cette branche). `git status` propre au départ.
2. Pour le test : lis le fichier sur HEAD et sur `origin/feat/multistop-e2e-2026-11-15`. Le seul écart attendu est l'import `PrivateChannel` et la méthode `test_isc39_wire_contract_channel_event_envelope` (placée juste après `test_isc39_3_stop_completed_payload_key_set_is_exact`). Reprends ces ajouts à l'identique depuis feat. Ne change rien d'autre dans le fichier.
3. Pour les EV : `git checkout origin/feat/multistop-e2e-2026-11-15 --` uniquement les deux dossiers listés ci-dessus (tous les fichiers de ces dossiers). Pas d'autre chemin.
4. Vérifie le diff : uniquement le fichier de test (import + une méthode) et des fichiers sous ces deux dossiers EV. Si un autre fichier apparaît, retire-le de l'index et arrête-toi.
5. Depuis `core/`, lance :
   `./vendor/bin/phpunit tests/Feature/MultiStop/MultiStopStopCompletedEventTest.php`
   Tu peux installer les dépendances en local sans commit si `vendor/` manque. Ne lance pas toute la suite.
6. Si PHPUnit est rouge, ne commit pas : rapporte l'échec et arrête-toi.
7. Si PHPUnit est vert : un seul commit, message exact :
   `test(multistop): ISC-39 wire contract + EV from feat/multistop`
   (pas de `wip:` final ; un `wip:` intermédiaire est inutile ici, le travail tient en une étape).
   L'enveloppe CI poussera le commit en fast-forward. Ne crée pas la PR toi-même (Nix l'ouvrira en draft après le run).

## Rapport final (obligatoire)
- SHA de départ (intégration) et SHA du commit d'écriture (s'il y a eu commit)
- liste des chemins ajoutés/modifiés
- confirmation : zéro chemin `MEMORY/**/ISA.md` dans le diff
- commande PHPUnit, nombre de tests/assertions, verdict VERT ou ROUGE
- si rouge : nom du test et message, sans secret
