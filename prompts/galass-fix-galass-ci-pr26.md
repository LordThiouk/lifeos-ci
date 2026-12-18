# Correctif ciblé : galass-ci PR #26 — Flutter 3.44.9 dans shorebird-patch.yml

Dépôt cible : `LordThiouk/galass-ci`. Branche : `feat/shorebird-fastlane-workflows` (tête attendue `6fc302a`). PR #26 (brouillon) vers `main`.
La revue pré-merge de la PR #26 a jugé la sécurité anti-fuite conforme. Seul blocage : `docs/patches/shorebird-patch.yml` (lignes 132, 140, 177, 185) et sa doc épinglent encore Flutter `3.44.8` au lieu de `3.44.9`.

## Règles strictes
- Travaille uniquement sur `feat/shorebird-fastlane-workflows`. Ne touche ni à `main` ni à une autre branche. Pas de force push.
- **Aucune fuite vers un dépôt public** : n'utilise pas `gh`, `ssh` ni `scp`. N'affiche, n'écris et ne commite aucun secret.
- Ne jamais utiliser Flutter `3.50.1`.
- **Aucun fichier ajouté ou modifié sous `.github/workflows/`.**
- **Aucun fichier parasite** : `task_done.md` à la racine du dépôt est interdit. Écris le résumé dans `/tmp/task_done.md`, puis vérifie `git status --porcelain`.
- N'invente aucun résultat : recopie la sortie brute réelle.

## À faire
1. Dans `docs/patches/shorebird-patch.yml`, remplacer Flutter `3.44.8` par `3.44.9` aux 4 endroits (lignes 132, 140, 177, 185 : `flutter-version` et `SHOREBIRD_FLUTTER_VERSION`, pour Android et iOS).
2. Dans `docs/SHOREBIRD_FASTLANE_CI.md`, aligner les mentions `3.44.8` sur `3.44.9` (notamment vers les lignes 84 et 128), en ajoutant une ligne qui précise que le passage à `3.44.9` évite le crash iOS connu sur les versions `< 3.44.9`. Ensuite `grep -n -E '3\.44\.8|3\.50\.1' docs/patches/ docs/SHOREBIRD_FASTLANE_CI.md README.md` ne doit plus rien trouver.
3. Vérifier qu'aucun fichier n'est ajouté ou modifié sous `.github/workflows/` : afficher `git diff --name-only` et `git status --porcelain`.
4. Exécuter RÉELLEMENT et afficher la sortie brute :
   1. `bash scripts/test_release_workflows_security.sh`
   2. `python3 -c "import yaml, glob; [yaml.safe_load(open(f)) for f in glob.glob('docs/patches/*.yml')]; print('YAML_OK')"`
5. Commiter uniquement les fichiers modifiés (`docs/patches/shorebird-patch.yml`, `docs/SHOREBIRD_FASTLANE_CI.md`) sur `feat/shorebird-fastlane-workflows`. Ne pousse pas toi-même : le workflow pousse.

## Fin
Résumé final dans `/tmp/task_done.md` : fichiers modifiés, SHA du commit, sorties brutes des vérifications.
