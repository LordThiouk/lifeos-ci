# F6 — Verify FullRun (étape 6) : verdict strict, LECTURE SEULE

Dépôt cible = celui du job, branche d'intégration du job. ISA = `IN_ISA`. Ton rôle = l'agent imposé par le workflow (code-reviewer, Silas ou Forge audit). Applique ta fiche d'agent à cette ISA, selon `skills/ISA/Workflows/FullRun.md` étape 6.

## Interdit
Aucun commit, aucune modification de fichier du dépôt, aucun tick/untick/replace/adopt/set, aucun push, aucun merge. Tu n'écris que `/tmp/task_done.md`. Ni `main`, ni force-push. Aucun secret, token ni adresse serveur dans le rapport. Timeout/quota → écrire ce qui est fait et STOP.

## Étapes
1. `git rev-parse HEAD`, branche. Lire l'ISA en entier (Goal, Criteria, Features, Verification, Decisions).
2. Prendre chaque critère coché `[x]` : ouvrir la preuve citée (fichier, test, commit, run) et vérifier qu'elle existe et soutient le critère. Échantillon minimum : tous les critères touchant auth, paiement, données perso, publication ; sinon au moins 10 critères répartis. Lancer `flutter test`/`flutter analyze` seulement si le dépôt est Flutter et que c'est permis (jamais `flutter build/run`, gradle).
3. Selon ton rôle :
   - **code-reviewer** : qualité du diff de l'intégration vs `main` (régressions, tests manquants, code mort, secrets committés).
   - **Silas** : par surface d'attaque (auth, entrées utilisateur, stockage local, réseau, logs, permissions) : une ligne par surface.
   - **Forge audit** : l'ISA est-elle honnête ? cases cochées sans preuve, critères vidés ou dédoublonnés sans trace, phase/progress incohérents, preuves postérieures au dernier commit.
4. Tout BLOCK = `fail`. Doute non levé = `fail`.

## Rapport (`/tmp/task_done.md`)
Première ligne exactement, JSON strict : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis : SHA relu, rôle, tableau des critères contrôlés (ID, preuve, OK/KO), findings, blockers. Séparer **PROUVÉ** (sortie d'outil/ligne de fichier) et **INTERPRÉTÉ**.
