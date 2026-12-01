# F6 — Verify FullRun (étape 6) : verdict strict, LECTURE SEULE, exécution groupée (< 8 min)

Dépôt cible = celui du job, branche d'intégration du job. ISA = `IN_ISA`. Ton rôle = l'agent imposé par le workflow (code-reviewer, Silas ou Forge audit). Applique ta fiche d'agent à cette ISA, selon `skills/ISA/Workflows/FullRun.md` étape 6.

## Interdit
Aucun commit, aucune modification de fichier du dépôt, aucun tick/untick/replace/adopt/set, aucun push, aucun merge. Tu n'écris que `/tmp/task_done.md`. Ni `main`, ni force-push. Aucun secret, token ni adresse serveur dans le rapport.

## Budget temps (CRITIQUE — ne jamais dépasser 8 min)
Tu as environ 8 minutes avant limite de quota. **Regroupe tes vérifications en 2 à 4 commandes bash groupées** (ne fais PAS 40 à 60 lectures de fichiers une par une) :
1. Commande 1 : `git rev-parse HEAD`, branche, `git diff --stat origin/main...HEAD`, lecture de l'ISA, `CheckCompleteness --json` (si présent), vérification en boucle bash de l'existence de tous les fichiers/SHA cités dans l'ISA.
2. Commande 2 : suite de tests du dépôt en une fois (`vendor/bin/phpunit` ou `php artisan test` pour Laravel ; pour Flutter, installer 3.44.8 hors dépôt dans `/tmp/fm/flutter` si absent puis `flutter analyze` + `flutter test` — jamais `flutter build/run` ni gradle) + `gitleaks` si disponible.
3. Commande 3 : contrôles ciblés propres à ton rôle (diff auth/paiement/données perso pour code-reviewer ; surfaces d'attaque pour Silas ; cohérence des cases/preuves/compteurs/anti-critères pour Forge).
4. Écris immédiatement `/tmp/task_done.md` et **termine sans attendre** (ne tourne pas en rond une fois les preuves réunies).

## Règles de verdict
- Tout BLOCK = `fail`. Doute non levé = `fail`.
- Si Flutter ne peut pas être téléchargé, écrire « tests non rejoués » (jamais de vert non mesuré).

## Rapport (`/tmp/task_done.md`)
Première ligne exactement, JSON strict : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis : SHA relu, rôle, résumé/tableau des critères contrôlés (ID, preuve, OK/KO), findings, blockers. Séparer **PROUVÉ** (sortie d'outil/ligne de fichier) et **INTERPRÉTÉ**.
