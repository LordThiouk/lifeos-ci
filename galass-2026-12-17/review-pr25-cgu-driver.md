# Pre-merge review — Galass_Driver PR #25 (fix/cgu-links-2026-12-17)

## Objectif
Revue pre-merge STRICTEMENT EN LECTURE SEULE de la branche `fix/cgu-links-2026-12-17` par rapport à `main` (PR #25 : ouverture fiable des liens CGU/Politique `http`/`https` sur Android 11+ et iOS).

## Règles strictes
- NE MODIFIE AUCUN FICHIER du dépôt et NE FAIS AUCUN COMMIT / PUSH.
- **Flutter obligatoire : version `3.44.8`** (JAMAIS `3.50.1`), installé dans `/tmp/flutter-sdk` si absent.
- Vérifie `git diff origin/main...HEAD` et `git diff --name-status origin/main...HEAD`.
- Vérifie :
  1. Absence totale de fichiers parasites (`task_done.md`, prompts, fichiers temporaires, secrets).
  2. `android/app/src/main/AndroidManifest.xml` : XML valide, intents `VIEW` pour `https` et `http` dans `<queries>`, rien d existant supprimé.
  3. `ios/Runner/Info.plist` : XML valide, `LSApplicationQueriesSchemes` (`https`, `http`), rien de cassé.
  4. `privacy_policy_screen.dart` : validation stricte `http`/`https` (refus de `javascript:`, `file:`, etc.), ouverture directe via `launchUrl(..., mode: LaunchMode.externalApplication)` avec fallback propre, et `linkifyPlainUrls` ne casse pas les `<a href="...">` ni les attributs `src="..."` existants.
  5. Qualité des tests ajoutés (`privacy_policy_url_test.dart`) + exécute `flutter test` (complet).

## Sortie attendue (`task_done.md`)
- Première ligne : `{"status":"pass"}` si tout est propre et vert, sinon `{"status":"fail"}`.
- Verdict clair, fichiers revus, version Flutter exacte, résultat exact de `flutter test`, et tout blocage ou remarque éventuelle.
