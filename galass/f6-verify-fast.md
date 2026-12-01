# F6 — Verify FullRun (étape 6) : verdict strict, LECTURE SEULE, commandes courtes (< 90 s chacune)

Dépôt cible = celui du job, branche d'intégration du job. ISA = `IN_ISA`. Ton rôle = l'agent imposé par le workflow (code-reviewer, Silas ou Forge audit). Applique ta fiche d'agent à cette ISA, selon `skills/ISA/Workflows/FullRun.md` étape 6.

## Interdit
Aucun commit, aucune modification de fichier du dépôt, aucun tick/untick/replace/adopt/set, aucun push, aucun merge. Tu n'écris que `/tmp/task_done.md`. Ni `main`, ni force-push. Aucun secret, token ni adresse serveur dans le rapport.

## Règle anti-timeout (CRITIQUE — coupe-circuit 180 s de silence + budget 8 min)
- **Ne lance JAMAIS une commande bash qui dure plus de 90 secondes** (sinon le coupe-circuit 180 s tue le modèle).
- **Ne chaîne JAMAIS `git clone flutter && flutter pub get && flutter test` dans une seule commande !** Découpe en appels séparés courts :
  - Appel A (< 30 s) : `git rev-parse HEAD`, branche, `git diff --stat origin/main...HEAD`, lecture de l'ISA, `CheckCompleteness --json` (si présent), vérification en boucle bash de l'existence des fichiers/SHA cités dans l'ISA.
  - Appel B (Flutter uniquement, si `command -v flutter` est vide, < 60 s) : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` (SEUL).
  - Appel C (Flutter uniquement, < 60 s) : `export PATH=/tmp/fm/flutter/bin:$PATH && flutter pub get && flutter analyze`.
  - Appel D (< 90 s) : tests seuls (`vendor/bin/phpunit` ou `php artisan test` pour Laravel ; `export PATH=/tmp/fm/flutter/bin:$PATH && flutter test` pour Flutter — jamais `flutter build/run` ni gradle).
  - Appel E (< 45 s) : contrôles ciblés propres à ton rôle (`code-reviewer` : diff auth/paiement/données perso ; `Silas` : une ligne par surface d'attaque ; `Forge` : honnêteté ISA / cases / preuves / compteurs) + `gitleaks` si présent.
- Écris immédiatement `/tmp/task_done.md` et **termine sans attendre**.

## Règles de verdict
- Tout BLOCK = `fail`. Doute non levé = `fail`.
- Si Flutter ne peut pas être téléchargé, écrire « tests non rejoués » (jamais de vert non mesuré).

## Rapport (`/tmp/task_done.md`)
Première ligne exactement, JSON strict : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis : SHA relu, rôle, résumé/tableau des critères contrôlés (ID, preuve, OK/KO), findings, blockers. Séparer **PROUVÉ** (sortie d'outil/ligne de fichier) et **INTERPRÉTÉ**.
