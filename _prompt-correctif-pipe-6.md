# Correctif pipeline lifeos-ci — passe 6 : le job raw-tests doit avoir le même environnement que le relecteur

## Contexte
- Dépôt LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (PR #143). Passes 4-5 : job `raw-tests` séparé puis `finalize` dans `.github/workflows/_agent-run.yml`.
- Constat réel (run 53190465606, PR antenly #105, F2 Silas, 20:55 Dakar) : Silas a rejoué les 3 tests F2 dans son job (ISC-7 2 passed en 19 min, ISC-8 2 passed en 23 min, ISC-9 3 passed en 19 min). Le job `raw-tests` a affiché « 3 commandes, 3 réussies » mais n'installe pas ffmpeg (ni probablement le reste de l'environnement produit : uv/projet, corpus HF, etc.) : les tests ont été SKIPPED (2 skipped, 2 skipped, 1 passed + 2 skipped) et un test sauté compte comme réussi. La porte mécanique ne prouve donc rien.

## À faire (générique)
1. Le job `raw-tests` doit préparer exactement le même environnement de test que le job du relecteur : mêmes étapes d'installation (ffmpeg version produit, uv + uv_project, hf_corpus/corpus_repo, dépendances système…), idéalement factorisées (action composite ou script partagé) pour ne plus diverger.
2. La porte doit compter les tests sautés à part (passed / failed / skipped). Si une commande n'a que des tests sautés, ou si le nombre de skipped dépasse celui du relecteur pour la même commande, la porte ne doit pas dire PASS : BLOCK explicite « tests sautés (environnement incomplet) ». Publier les 3 compteurs dans la sortie publique.
3. Tests automatisés pour ces cas dans `opencode/tests/` ; ShellCheck, actionlint et run-all verts ; donner les compteurs.
4. Ne jamais toucher `models.txt`, `tools/annotation-clips`, `tools/engine-bench`. Commits sur cette branche uniquement, push normal, pas de force-push, pas de merge. Commits intermédiaires dès qu'un morceau est vert. Supprimer ce fichier prompt dans le dernier commit.
