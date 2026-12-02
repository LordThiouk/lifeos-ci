# Correctif : le run s'arrête dès que l'agent a fini, et l'agent va droit au but

Dépôt : LordThiouk/lifeos-ci, branche courante. Tu modifies uniquement ce dépôt.

## Problème
1. Parfois l'agent opencode a fini (rapport `/tmp/task_done.md` écrit, commit fait) mais le run GitHub continue jusqu'au timeout : temps et quota perdus.
2. L'agent tourne en rond (relectures, re-tests, re-planification) au lieu d'exécuter la tâche directement.

## À faire
1. Lis `.github/workflows/_agent-run.yml` et `opencode/` (superviseur, chien de garde, watchdog, autosave, live log) pour comprendre comment opencode est lancé et surveillé.
2. Arrêt automatique : dès que l'agent a fini, le harnais arrête proprement opencode et passe aux étapes de fin (push wip/commit, verdict, notify). Signal de fin fiable, choix justifié dans le rapport :
   - `/tmp/task_done.md` présent avec une 1re ligne JSON valide (format déjà attendu par la porte verdict), puis courte grâce (30 à 60 s) pour finir l'écriture et le commit ;
   - et/ou opencode inactif (plus de sortie ni d'écriture) après que task_done.md existe.
   Le push des commits et la porte verdict s'exécutent toujours après l'arrêt. Le statut final est `ok` (pas `timeout`) quand l'arrêt vient de cette détection.
3. Agent direct : ajoute au préambule commun des agents (là où il est construit dans `opencode/`) des consignes courtes : exécuter la tâche tout de suite, pas de re-planification répétée, ne pas relire plusieurs fois les mêmes fichiers, lancer les tests une fois puis corriger, écrire `/tmp/task_done.md` dès que c'est fini puis s'arrêter immédiatement.
4. Tests : ajoute `opencode/tests/agent-autostop-test.sh` (agent factice qui écrit task_done.md puis reste bloqué : coupé en moins de 2 min, statut ok, étapes de fin exécutées ; agent qui n'écrit rien : comportement timeout inchangé). Ajoute-le à `run-all.sh`. Lance toute la suite `opencode/tests/run-all.sh` et la validation YAML/actionlint ; tout doit passer.

## Interdits
Pas de push sur main, pas de merge, pas de dépôts Galass ni Antenly, aucun secret affiché, pas de `HF_TOKEN`. Ne casse pas le chien de garde, la porte quota, la porte verdict, ni le correctif de concurrence en cours sur une autre branche.

## Rapport
Écris `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` si tests et YAML passent et que le commit est fait, sinon `{"status":"fail"}`. Ensuite : fichiers modifiés, signal de fin choisi et pourquoi, résultat des tests (OK/KO), SHA du commit. Puis arrête-toi.
