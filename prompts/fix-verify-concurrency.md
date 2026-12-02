# Correctif : concurrence des verify en lecture seule (_agent-run.yml)

Problème prouvé : `.github/workflows/_agent-run.yml` ligne ~118, `concurrency.group: agent-${{ inputs.target_repo }}-${{ inputs.branch }}` avec `cancel-in-progress: false`. Quand on lance plusieurs verify par feature sur la même branche, GitHub garde 1 run actif + 1 en attente et annule les autres (26 runs annulés le 2026-12-02).

À faire :
1. Pour les runs en lecture seule (verify : forge-audit, silas, code-review ; repérer la même condition que `READ_ONLY_TARGET`), le groupe inclut aussi `job_name` (et `feature` si présent), pour que plusieurs verify tournent en parallèle sur la même branche. Les runs qui écrivent (build, task, close) gardent le groupe actuel par dépôt+branche.
2. Les verify ne poussent rien sur la branche cible (état sur `verify/*` seulement) : vérifier que deux verify parallèles n'écrivent pas la même ref `verify/*` en même temps (clé par ISA+feature+rôle) ; si conflit possible, rendre la clé unique.
3. Test bash dans `opencode/tests/` qui vérifie l'expression du groupe (verify = avec job_name ; build = sans), ajouté à `run-all.sh`. Lancer toute la suite de tests et la validation YAML.

Interdits : pas de push sur main, pas de merge, ne pas toucher aux dépôts Galass, pas de secrets, pas de HF_TOKEN.

Rapport `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis diff résumé (fichier:ligne), sortie des tests, commit.
