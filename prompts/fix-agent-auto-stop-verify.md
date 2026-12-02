# Finir le correctif arrêt auto : vérifier et réparer seulement

Dépôt LordThiouk/lifeos-ci, branche courante (le code est déjà là : `opencode/autostop-watch.sh`, `opencode/tests/agent-autostop-test.sh`, `_agent-run.yml`, `opencode/ci-preamble.md`, `run-all.sh`).
Ne réécris rien qui marche. Va droit au but, pas de relecture en boucle.

1. Lance `bash opencode/tests/run-all.sh` une fois, et actionlint/validation YAML sur `.github/workflows/`.
2. Si quelque chose échoue, corrige au plus juste et relance seulement ce qui a échoué, puis la suite complète une dernière fois.
3. Commit (pas de push sur main, pas de merge, aucun secret, ne touche à aucun autre dépôt).
4. Écris `/tmp/task_done.md` : 1re ligne `{"status":"pass"}` si tout passe, sinon `{"status":"fail"}` ; puis compte OK/KO de chaque test, résultat actionlint, SHA. Arrête-toi aussitôt.
