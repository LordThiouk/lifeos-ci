# Contrôle de non-régression : suite de tests du dépôt cible (aucun code)

1. Depuis la racine du dépôt cible, note la sortie de `ffmpeg -version | head -1`.
2. Lance en arrière-plan :
   `nohup env UV_PYTHON=3.12 uv run --directory api pytest -q -rf -p no:cacheprovider > /tmp/suite.log 2>&1 &`
3. Puis répète, un appel à la fois, avec une phrase d'avancement : `sleep 45; tail -n 3 /tmp/suite.log`,
   jusqu'à la ligne de résumé (passed / failed).
4. N'édite aucun fichier, ne committe rien, ne pousse rien.
5. Dernier acte : /tmp/task_done.md, 1re ligne {"status":"pass"} si aucun échec, sinon {"status":"fail"},
   puis la ligne ffmpeg, la ligne de résumé et la liste des tests en échec (lignes FAILED).
