# Tâche — Activer Flutter 3.44.9 dans `_agent-run.yml` pour les jobs `task` et `build` (TDD rouge → vert)

## Contexte
Dans `.github/workflows/_agent-run.yml`, la détection Flutter (`steps.detect.outputs.flutter`) et l'étape `subosito/flutter-action@v2` existent déjà (vers les lignes 960–1030), mais elles sont restreintes par `inputs.read_only_target` (donc actives uniquement en `verify`/`max`, pas en `task` ni en `build`), et épinglées à `3.44.8` alors que `galass-ci` utilise `3.44.9`.

Résultat : les jobs `opencode` de correctifs sur `Galass_Rider` et `Galass_Driver` ne peuvent pas exécuter `flutter analyze` ni `flutter test` pour prouver le TDD (test rouge → fix → test vert) avant de pousser.

## Objectif strict
1. Lire `.github/workflows/_agent-run.yml` autour de la détection `flutter` et de l'étape `subosito/flutter-action@v2` (et toute étape `flutter pub get` associée).
2. Suivre la règle **TDD (rouge → vert)** :
   - Écrire d'abord un petit test ciblé (dans `tests/` ou à côté des tests existants du dépôt — vérifier la structure des tests existants dans `lifeos-ci`) qui vérifie :
     a. `.github/workflows/_agent-run.yml` est un YAML valide ;
     b. l'étape `subosito/flutter-action@v2` utilise `flutter-version: '3.44.9'` ;
     c. sa condition `if:` s'active sur `steps.detect.outputs.flutter == 'true'` **sans** imposer `inputs.read_only_target` (afin que `task`, `build`, `verify`, `max` sur un dépôt Flutter aient tous le SDK).
   - Exécuter ce test AVANT la modification et consigner la preuve **ROUGE** (échec attendu).
3. Modifier `.github/workflows/_agent-run.yml` de façon minimale :
   - Retirer la restriction `inputs.read_only_target &&` de la détection/installation Flutter (tout en gardant `steps.detect.outputs.flutter == 'true'` pour que les dépôts non-Flutter comme `antenly`, `lifeos`, `galass-ci`, `Galass_backend` n'installent jamais Flutter).
   - Mettre `flutter-version: '3.44.9'` (avec `channel: stable` et `cache: true`, aligné sur `galass-ci/flutter-check.yml`).
   - Vérifier si `flutter pub get` est lancé ou laissé à l'agent : ne rien casser pour `read_only_target`.
4. Ré-exécuter le test ciblé + les tests existants du dépôt concernés et consigner la preuve **VERT**.
5. Éléments obligatoires :
   - Mettre à jour `CHANGELOG.md` (si présent dans le dépôt ; sinon le mentionner dans le compte rendu).
   - Mettre à jour `docs/CODEMAPS/` si un codemap documente `_agent-run.yml` (sinon le mentionner dans le compte rendu).
   - Garder le test ciblé dans le commit.
6. Ne toucher à aucun autre workflow, aucun secret, aucune règle de sécurité/gitleaks.
7. Ne jamais pousser ni ouvrir de PR toi-même : committe proprement en local et écris `task_done.md` valide avec `{"status":"pass"}` et les preuves rouge → vert.